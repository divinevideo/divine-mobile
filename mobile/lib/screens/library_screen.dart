// ABOUTME: Screen for browsing and managing saved video clips and drafts
// ABOUTME: Shows tabs for clips and drafts with preview, delete, and import options

import 'package:divine_ui/divine_ui.dart';
import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/clip_gallery_save/clip_gallery_save_cubit.dart';
import 'package:openvine/blocs/clips_library/clips_library_bloc.dart';
import 'package:openvine/blocs/drafts_library/draft_clip_conversion_cubit.dart';
import 'package:openvine/blocs/drafts_library/drafts_library_bloc.dart';
import 'package:openvine/blocs/gallery_clip_import/gallery_clip_import_cubit.dart';
import 'package:openvine/blocs/imported_clip_check/imported_clip_check_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/mixins/reduced_motion_tab_controller_mixin.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion/stop_motion_frame_ops.dart';
import 'package:openvine/models/video_editor/split_screen_layout.dart';
import 'package:openvine/models/video_publish/video_publish_state.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/draft_clip_conversions_provider.dart';
import 'package:openvine/providers/layer_rasterizer_provider.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/router/creation_session_guard.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/feed/video_feed_page.dart';
import 'package:openvine/screens/gallery_clip_import/gallery_clip_import_page.dart';
import 'package:openvine/screens/video_editor/video_editor_screen.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';
import 'package:openvine/services/video_editor/draft_render_parameters_service.dart';
import 'package:openvine/services/video_editor/video_editor_clip_library_save_service.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/widgets/library/imported_clip_check.dart';
import 'package:openvine/widgets/library/library.dart';
import 'package:openvine/widgets/library/library_reaction_progress_host.dart';
import 'package:openvine/widgets/library/series_tab.dart';
import 'package:openvine/widgets/video_clip/clip_crop_guide.dart';
import 'package:openvine/widgets/video_editor/effects_editor/looks_missing_sheet.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/animated_stickers_missing_sheet.dart';
import 'package:unified_logger/unified_logger.dart';

/// Whether the library is stacked above an active creation screen.
bool _coversCreationSession(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  return router != null &&
      hasCreationSessionInRouteStack(
        router.routerDelegate.currentConfiguration,
      );
}

/// Which tabs the library shows.
enum LibraryTabsMode {
  /// Drafts, Series, Clips, From others and Sounds — the standalone library.
  allTabs,

  /// Drafts, Clips and From others. Opened from the recorder, where a saved
  /// sound is not something the current session can pick up.
  withoutSounds,
}

/// Stable indices for [LibraryScreen.initialTabIndex]. The displayed order
/// is independent, so existing links keep opening the same tab.
enum _LibraryTab {
  drafts,
  clips,
  fromOthers,
  sounds,
  series;

  /// Whose clips the grid shows on this tab, or `null` for a tab without
  /// the clip grid.
  ClipOwnershipScope? get clipScope => switch (this) {
    _LibraryTab.clips => ClipOwnershipScope.own,
    _LibraryTab.fromOthers => ClipOwnershipScope.fromOthers,
    _LibraryTab.drafts || _LibraryTab.sounds || _LibraryTab.series => null,
  };
}

/// Tabs the library shows, in bar order.
///
/// Selection mode renders inside a sheet that only adds clips, so it keeps
/// just the two clip tabs. Series and Sounds belong to the standalone screen.
List<_LibraryTab> _libraryTabs({
  required bool selectionMode,
  required LibraryTabsMode tabsMode,
  required bool showSeries,
}) {
  if (selectionMode) return const [_LibraryTab.clips, _LibraryTab.fromOthers];
  return switch (tabsMode) {
    LibraryTabsMode.allTabs => [
      _LibraryTab.drafts,
      if (showSeries) _LibraryTab.series,
      _LibraryTab.clips,
      _LibraryTab.fromOthers,
      _LibraryTab.sounds,
    ],
    LibraryTabsMode.withoutSounds => const [
      _LibraryTab.drafts,
      _LibraryTab.clips,
      _LibraryTab.fromOthers,
    ],
  };
}

/// Position in [tabs] of the tab [initialTabIndex] names, falling back to
/// Clips when this mode does not show it.
int _initialTabPosition(List<_LibraryTab> tabs, int initialTabIndex) {
  final tab =
      _LibraryTab.values[initialTabIndex.clamp(
        0,
        _LibraryTab.values.length - 1,
      )];
  final position = tabs.indexOf(tab);
  return position >= 0 ? position : tabs.indexOf(_LibraryTab.clips);
}

class LibraryScreen extends ConsumerWidget {
  /// Route name for drafts path.
  static const draftsRouteName = 'drafts';

  /// Path for drafts route.
  static const String draftsPath = RoutePaths.libraryDrafts;

  /// Route name for clips path.
  static const clipsRouteName = 'clips';

  /// Path for clips route.
  static const String clipsPath = RoutePaths.libraryClips;

  /// Route name for the recorder's library (drafts + clips, no sounds).
  static const clipsOnlyRouteName = 'clipsOnly';

  /// Path for the recorder's library (drafts + clips, no sounds).
  static const String clipsOnlyPath = RoutePaths.libraryClipsOnly;

  /// Route name for sounds path.
  static const soundsRouteName = 'sounds';

  /// Path for sounds route.
  static const String soundsPath = RoutePaths.librarySounds;

  /// [initialTabIndex] of the Drafts tab.
  static const draftsTabIndex = 0;

  /// [initialTabIndex] of the Clips tab.
  static const clipsTabIndex = 1;

  /// [initialTabIndex] of the From others tab.
  static const fromOthersTabIndex = 2;

  /// [initialTabIndex] of the Sounds tab.
  static const soundsTabIndex = 3;

  const LibraryScreen({
    super.key,
    this.initialTabIndex = 0,
    this.selectionMode = false,
    this.tabsMode = LibraryTabsMode.allTabs,
    this.clipTypeFilter = LibraryClipTypeFilter.all,
    this.allowsMixedClipTypes = false,
    this.includeAutosaveDraft = true,
    this.editorClips = const [],
    this.scrollController,
    this.cropGuideAspectRatio,
    this.cropGuideShape = SplitScreenCellShape.rectangle,
    this.maxSelectedClips,
  });

  /// The timeline picker accepts every shape and previews the composition's
  /// crop. Import fits a copy to that shape; the library source stays intact.
  factory LibraryScreen.editorPicker({
    required List<DivineVideoClip> editorClips,
    ScrollController? scrollController,
  }) => LibraryScreen(
    initialTabIndex: clipsTabIndex,
    selectionMode: true,
    allowsMixedClipTypes: true,
    editorClips: editorClips,
    scrollController: scrollController,
    cropGuideAspectRatio: editorClips.firstOrNull?.targetAspectRatio.value,
  );

  /// Index of the tab to show when the screen opens: [draftsTabIndex],
  /// [clipsTabIndex], [fromOthersTabIndex] or [soundsTabIndex]. A tab the
  /// current mode does not show opens Clips instead.
  final int initialTabIndex;

  /// When true, enables multi-select mode for adding clips to the editor.
  ///
  /// In selection mode:
  /// - Only the Clips and From others tabs are shown
  /// - Clips can be multi-selected via [ClipsLibraryBloc]
  /// - A header shows remaining duration and "Add" button
  /// - Selected clips are added to the video editor on confirmation
  final bool selectionMode;

  /// Controls whether all tabs are shown or only the clips content.
  final LibraryTabsMode tabsMode;

  /// Restricts which clip types the clips tab shows. Set by the recorder
  /// entry-point to the current mode's type (stop-motion vs normal video);
  /// [LibraryClipTypeFilter.all] for the standalone library and for the
  /// editor's picker.
  final LibraryClipTypeFilter clipTypeFilter;

  /// Whether one selection may combine stop-motion sets and normal video
  /// clips. On for the editor's picker, whose import converts each picked
  /// clip to the composition's shape; off everywhere else, where the two
  /// types have no shared timeline to land on.
  final bool allowsMixedClipTypes;

  /// Whether the drafts tab lists the in-progress autosave draft. Off for the
  /// recorder entry-point, which opens on top of the session writing it.
  final bool includeAutosaveDraft;

  /// Current editor clips, used to calculate remaining duration and
  /// target aspect ratio in selection mode.
  final List<DivineVideoClip> editorClips;

  /// Optional scroll controller, e.g. from a parent [DraggableScrollableSheet].
  final ScrollController? scrollController;

  /// The shape picked clips will be cropped to, drawn over every thumbnail —
  /// a split-screen cell's. Clips of any shape can be picked then, since the
  /// crop decides the shape. `null` when picked clips keep their frame.
  final double? cropGuideAspectRatio;

  /// The shape inside [cropGuideAspectRatio] the clips are cut to, such as
  /// the circle of a round window.
  final SplitScreenCellShape cropGuideShape;

  /// The most clips one pick may hold — a split-screen layout's free cells.
  /// At one, a tap swaps the picked clip; `null` sets no limit.
  final int? maxSelectedClips;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (kIsWeb) {
      return const _LibraryWebUnavailableScreen();
    }

    final clipLibraryService = ref.watch(clipLibraryServiceProvider);
    final draftStorageService = ref.watch(draftStorageServiceProvider);
    final showSeries =
        !selectionMode &&
        tabsMode == LibraryTabsMode.allTabs &&
        ref.watch(canPostIntoSeriesProvider);
    final tabs = _libraryTabs(
      selectionMode: selectionMode,
      tabsMode: tabsMode,
      showSeries: showSeries,
    );
    final initialTab = tabs[_initialTabPosition(tabs, initialTabIndex)];

    final view = _LibraryView(
      showSeries: showSeries,
      initialTabIndex: initialTabIndex,
      selectionMode: selectionMode,
      tabsMode: tabsMode,
      editorClips: editorClips,
      scrollController: scrollController,
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider<ClipsLibraryBloc>(
          key: ValueKey((
            clipLibraryService,
            clipTypeFilter,
            allowsMixedClipTypes,
            cropGuideAspectRatio != null,
            maxSelectedClips,
          )),
          create: (_) {
            final editorClipIds = selectionMode
                ? editorClips.map((c) => c.id).toSet()
                : ref.read(clipManagerProvider).clips.map((c) => c.id).toSet();
            return ClipsLibraryBloc(
              clipLibraryService: clipLibraryService,
              sharedPreferences: ref.read(sharedPreferencesProvider),
              clipTypeFilter: clipTypeFilter,
              allowsMixedClipTypes: allowsMixedClipTypes,
              allowsMixedAspectRatios: cropGuideAspectRatio != null,
              maxSelectedClips: maxSelectedClips,
              // The account the library service lists clips for, so a clip
              // counts as someone else's under the same identity that scopes
              // the library itself.
              viewerPubkey: clipLibraryService.ownerPubkey,
              scope: initialTab.clipScope ?? ClipOwnershipScope.own,
            )..add(
              ClipsLibraryLoadRequested(
                preSelectedIds: editorClipIds,
                disabledClipIds: selectionMode ? editorClipIds : const {},
              ),
            );
          },
        ),
        BlocProvider<DraftsLibraryBloc>(
          key: ValueKey((draftStorageService, includeAutosaveDraft)),
          create: (_) => DraftsLibraryBloc(
            draftStorageService: draftStorageService,
            changes: ref
                .read(databaseProvider)
                .tableUpdates(
                  TableUpdateQuery.onTable(ref.read(databaseProvider).drafts),
                )
                .map((_) {}),
            includeAutosaveDraft: includeAutosaveDraft,
          )..add(const DraftsLibraryLoadRequested()),
        ),
        BlocProvider<DraftClipConversionCubit>(
          key: ValueKey((draftStorageService, clipLibraryService)),
          create: (context) {
            // Read now: the render outlives this screen when the user leaves
            // mid-conversion, and `ref` is unusable once it unmounts.
            final renderParameters = DraftRenderParametersService(
              rasterizer: ref.read(layerRasterizerProvider),
            );
            final bakeCapturedChromaKey = ref
                .read(clipManagerProvider.notifier)
                .bakeCapturedChromaKey;
            return DraftClipConversionCubit(
              conversions: ref.read(draftClipConversionsProvider),
              loadDraft: draftStorageService.getValidatedDraftById,
              renderDraft: (draft) =>
                  VideoEditorClipLibrarySaveService.renderDraftForLibrary(
                    draft: draft,
                    renderParameters: renderParameters,
                    renderId: '${draft.id}_clip_library_convert',
                    bakeCapturedChromaKey: bakeCapturedChromaKey,
                    chooseMissingStickers: (missing) async {
                      if (!context.mounted ||
                          ModalRoute.isCurrentOf(context) == false) {
                        return null;
                      }
                      return showAnimatedStickersMissingSheet(context, missing);
                    },
                    chooseMissingLooks: () async {
                      if (!context.mounted ||
                          ModalRoute.isCurrentOf(context) == false) {
                        return null;
                      }
                      return showLooksMissingSheet(context);
                    },
                  ),
              saveClip: clipLibraryService.saveClip,
              discardClip:
                  VideoEditorClipLibrarySaveService.cleanupFlattenedClip,
            );
          },
        ),
        if (_offersGalleryImport(selectionMode: selectionMode))
          const GalleryClipImportProvider(),
        const ClipGallerySaveProvider(),
        const ImportedClipCheckProvider(),
      ],
      child: switch (cropGuideAspectRatio) {
        final aspectRatio? => ClipCropGuide(
          aspectRatio: aspectRatio,
          shape: cropGuideShape,
          child: view,
        ),
        null when !selectionMode => LibraryReactionProgressHost(child: view),
        null => view,
      },
    );
  }
}

/// Whether the library offers to bring clips back from the device gallery.
///
/// Only where the platform can check a clip's C2PA credential, and not in the
/// picker sheet, which only adds clips that are already in the library.
bool _offersGalleryImport({required bool selectionMode}) =>
    !selectionMode && ClipProvenanceVerifier.isSupportedPlatform;

class _LibraryView extends ConsumerStatefulWidget {
  const _LibraryView({
    required this.showSeries,
    required this.initialTabIndex,
    required this.selectionMode,
    required this.tabsMode,
    required this.editorClips,
    required this.scrollController,
  });

  final int initialTabIndex;
  final bool selectionMode;
  final LibraryTabsMode tabsMode;
  final bool showSeries;

  final List<DivineVideoClip> editorClips;
  final ScrollController? scrollController;

  @override
  ConsumerState<_LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends ConsumerState<_LibraryView>
    with TickerProviderStateMixin, ReducedMotionTabControllerMixin {
  static const _logName = 'LibraryScreen';

  final GlobalKey _libraryContentKey = GlobalKey();

  late int _activeTabIndex;

  /// Set while "Create video" keeps and clears the old session, until the
  /// editor it opens is on screen. A second tap in that window started a
  /// second keep, and the first tap's clear ended the session it was keeping.
  bool _isReplacingSession = false;

  /// Tabs of the current mode, in bar order. See [_libraryTabs].
  List<_LibraryTab> get _tabs => _libraryTabs(
    showSeries: widget.showSeries,
    selectionMode: widget.selectionMode,
    tabsMode: widget.tabsMode,
  );

  @override
  int get tabCount => _tabs.length;

  @override
  int get initialTabIndex => _initialTabPosition(_tabs, widget.initialTabIndex);

  _LibraryTab get _activeTab =>
      _tabs[_activeTabIndex.clamp(0, _tabs.length - 1)];

  /// Whether the active tab shows the clip grid: Clips or From others.
  bool get _isClipsTabActive => _activeTab.clipScope != null;

  bool get _shouldAutoOpenSelectionMode =>
      !widget.selectionMode && widget.tabsMode == LibraryTabsMode.withoutSounds;

  bool _isSelectionEnabled(ClipsLibraryState state) =>
      widget.selectionMode || state.isLibrarySelectionMode;

  bool _isSelectionModeLockedToCloseOnly(ClipsLibraryState state) =>
      _shouldAutoOpenSelectionMode &&
      state.didAutoOpenSelectionMode &&
      state.isLibrarySelectionMode;

  @override
  void initState() {
    super.initState();
    _activeTabIndex = initialTabIndex;

    Log.info(
      '📚 ClipLibrary opened (selectionMode: ${widget.selectionMode})',
      name: 'LibraryScreen',
      category: LogCategory.video,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncTabController();
  }

  @override
  void didUpdateWidget(_LibraryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Inserting or hiding Series must not change which clip grid is open.
    final previous = _libraryTabs(
      selectionMode: oldWidget.selectionMode,
      tabsMode: oldWidget.tabsMode,
      showSeries: oldWidget.showSeries,
    )[_activeTabIndex];
    final next = _tabs.indexOf(previous);
    if (syncTabController(index: next < 0 ? 0 : next)) {
      _activeTabIndex = tabController.index;
    }
  }

  @override
  void onTabChanged() {
    if (!mounted) return;
    if (_activeTabIndex == tabController.index) return;
    setState(() {
      _activeTabIndex = tabController.index;
    });

    final clipsBloc = context.read<ClipsLibraryBloc>();
    final clipsState = clipsBloc.state;
    if (_activeTab.clipScope case final scope?) {
      clipsBloc.add(ClipsLibraryScopeChanged(scope));
    }
    // Leaving the clip tabs drops a selection the user opened themselves. An
    // auto-opened one mirrors the recorder session that sent us here, so
    // clearing it on a peek at Drafts would lose that session's clips.
    if (!widget.selectionMode &&
        clipsState.isLibrarySelectionMode &&
        !_isSelectionModeLockedToCloseOnly(clipsState) &&
        !_isClipsTabActive) {
      clipsBloc.add(const ClipsLibraryExitSelectionMode());
    }
  }

  void _showSnackBar(
    BuildContext context, {
    required String label,
    bool error = false,
    String? actionLabel,
    VoidCallback? onActionPressed,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      DivineSnackbarContainer.snackBar(
        label,
        error: error,
        actionLabel: actionLabel,
        onActionPressed: onActionPressed,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  /// Runs [operation] without awaiting it, logging a failure under this
  /// screen's log route.
  void _detach(Future<void> operation, String description) => runDetached(
    operation,
    description,
    logName: _logName,
    category: LogCategory.ui,
  );

  Future<void> _confirmEmptyTrash(
    BuildContext context,
    ClipsLibraryBloc clipsBloc, {
    required int trashedCount,
  }) async {
    final navigator = Navigator.of(context);
    final confirmed = await VineBottomSheetPrompt.show<bool>(
      context: context,
      sticker: .alert,
      title: context.l10n.libraryTrashEmptyConfirmTitle,
      subtitle: context.l10n.libraryTrashEmptyConfirmMessage(trashedCount),
      additionalText: context.l10n.libraryDeleteClipsWarning,
      primaryButtonText: context.l10n.libraryDeleteConfirm,
      secondaryButtonText: context.l10n.commonCancel,
      onPrimaryPressed: () => navigator.pop(true),
      onSecondaryPressed: () => navigator.pop(false),
    );

    if (confirmed != true || !context.mounted) return;
    clipsBloc.add(const ClipsLibraryEmptyTrash());
  }

  /// Value of the sort-menu row that leads to the grid size options.
  ///
  /// Not a [ClipSort], so it can never collide with a sort key.
  static const _gridSizeMenuValue = 'grid-size';

  Future<void> _openSortMenu(
    BuildContext context,
    ClipsLibraryBloc clipsBloc,
    ClipSort currentSort,
  ) async {
    final selected = await VineBottomSheetSelectionMenu.show(
      context: context,
      selectedValue: currentSort.persistenceKey,
      options: [
        VineBottomSheetSelectionOptionData(
          label: context.l10n.librarySortNewestCreation,
          value: ClipSort.newestCreation.persistenceKey,
          leadingIcon: .arrowFatLineDown,
        ),
        VineBottomSheetSelectionOptionData(
          label: context.l10n.librarySortOldestCreation,
          value: ClipSort.oldestCreation.persistenceKey,
          leadingIcon: .arrowFatLineUp,
        ),
        VineBottomSheetSelectionOptionData(
          label: context.l10n.librarySortLongestClip,
          value: ClipSort.longestClip.persistenceKey,
          leadingIcon: .arrowUp,
        ),
        VineBottomSheetSelectionOptionData(
          label: context.l10n.librarySortShortestClip,
          value: ClipSort.shortestClip.persistenceKey,
          leadingIcon: .arrowDown,
        ),
        VineBottomSheetSelectionOptionData(
          label: context.l10n.librarySortSquareFirst,
          value: ClipSort.squareFirst.persistenceKey,
          leadingIcon: .cropSquare,
        ),
        VineBottomSheetSelectionOptionData(
          label: context.l10n.librarySortVerticalFirst,
          value: ClipSort.verticalFirst.persistenceKey,
          leadingIcon: .cropPortrait,
        ),
        // Sort order and grid density are both "how this grid is shown", so
        // they share the one toolbar affordance. A button of its own would
        // have to fit a row that already collapses its title to nothing.
        VineBottomSheetSelectionOptionData(
          label: context.l10n.libraryGridSizeLabel,
          value: _gridSizeMenuValue,
          leadingIcon: .gridNine,
        ),
      ],
    );

    if (selected == null || !context.mounted) return;
    if (selected == _gridSizeMenuValue) {
      await _openGridSizeMenu(context, clipsBloc);
      return;
    }
    clipsBloc.add(
      ClipsLibrarySortChanged(ClipSort.fromPersistenceKey(selected)),
    );
  }

  int? _gridColumnOffset(BuildContext context) {
    // The tab body fills the library content after panel and safe-area
    // insets. Read its current width in case the window was resized while a
    // menu was open.
    final width = _libraryContentKey.currentContext?.size?.width;
    if (width == null) return null;
    return context.adaptiveLayout.gridColumns(
          compact: ClipGridColumns.initial,
          width: width,
        ) -
        ClipGridColumns.initial;
  }

  /// The way to the column count that does not need a pinch.
  ///
  /// Pinching the grid is the primary gesture, but assistive technology
  /// cannot perform it, and the count is a persisted preference rather than a
  /// transient view state — without this it would be one a screen-reader user
  /// could never set.
  Future<void> _openGridSizeMenu(
    BuildContext context,
    ClipsLibraryBloc clipsBloc,
  ) async {
    final extraColumns = _gridColumnOffset(context);
    if (extraColumns == null) return;
    final selected = await VineBottomSheetSelectionMenu.show(
      context: context,
      selectedValue: '${clipsBloc.state.gridColumnCount}',
      options: [
        for (
          var columns = ClipGridColumns.min;
          columns <= ClipGridColumns.max;
          columns++
        )
          VineBottomSheetSelectionOptionData(
            label: context.l10n.libraryGridSizeColumns(columns + extraColumns),
            value: '$columns',
            leadingIcon: .gridNine,
          ),
      ],
    );

    final columns = int.tryParse(selected ?? '');
    if (columns == null) return;
    if (!context.mounted) return;
    clipsBloc.add(ClipsLibraryGridColumnsChanged(columns));
    final currentOffset = _gridColumnOffset(context);
    if (currentOffset == null) return;
    announceDetached(
      context,
      context.l10n.libraryGridSizeColumns(columns + currentOffset),
      description: 'announce library grid columns',
      logName: _logName,
    );
  }

  Future<void> _createVideoFromSelected(
    BuildContext context, {
    required List<DivineVideoClip> selectedClips,
    required ClipsLibraryBloc clipsBloc,
  }) async {
    if (selectedClips.isEmpty) return;

    if (widget.selectionMode) {
      final disabledIds = widget.editorClips.map((c) => c.id).toSet();
      final newClips = selectedClips
          .where((c) => !disabledIds.contains(c.id))
          .toList();
      final usableClips = await _usableClips(context, clipsBloc, newClips);
      if (usableClips == null || !context.mounted) return;
      // The check can finish while this page is closing or behind another
      // one, and the pop would then close a different page.
      if (ModalRoute.isCurrentOf(context) != true) return;
      clipsBloc.add(const ClipsLibraryClearSelection());
      context.pop(usableClips);
      return;
    }

    if (_isReplacingSession) return;
    _isReplacingSession = true;
    var replaced = false;
    try {
      final usableClips = await _usableClips(context, clipsBloc, selectedClips);
      if (usableClips == null || !context.mounted) return;
      replaced = await _replaceSessionWith(context, usableClips);
    } finally {
      if (!replaced) _isReplacingSession = false;
    }
    if (!replaced) return;
    if (!context.mounted) {
      _isReplacingSession = false;
      return;
    }
    final editorClosed = const VideoEditorRouteData(
      from: VideoEditorScreen.libraryOrigin,
    ).push<void>(context);
    // The router opens the editor on the next frame, and until then this
    // route is still current. Releasing after that frame, not after the
    // editor closes, keeps the button live if the editor leaves by a route
    // this screen never sees popped.
    SchedulerBinding.instance.addPostFrameCallback(
      (_) => _isReplacingSession = false,
    );
    await editorClosed;
    // Re-sync selection with ClipManager after returning from editor.
    if (!context.mounted) return;
    final currentClipIds = ref
        .read(clipManagerProvider)
        .clips
        .map((c) => c.id)
        .toSet();
    clipsBloc.add(ClipsLibraryLoadRequested(preSelectedIds: currentClipIds));
  }

  /// The clips to use for the picked [clips], or null when one of them cannot
  /// be used. Those without a camera proof leave the selection, so the rest
  /// can be used.
  Future<List<DivineVideoClip>?> _usableClips(
    BuildContext context,
    ClipsLibraryBloc clipsBloc,
    List<DivineVideoClip> clips,
  ) => usableLibraryClips(
    context,
    clips,
    onRefused: (withoutProof) {
      for (final clip in withoutProof) {
        if (!clipsBloc.state.selectedClipIds.contains(clip.id)) continue;
        clipsBloc.add(ClipsLibraryToggleSelection(clip));
      }
      // The others passed, which was saved with them; without this the grid
      // would hand out the copies from before and check them again.
      clipsBloc.add(const ClipsLibraryClipsChanged());
    },
  );

  /// Keeps the unfinished session as a draft, then replaces it with
  /// [selectedClips]. Returns whether the editor should open on them.
  Future<bool> _replaceSessionWith(
    BuildContext context,
    List<DivineVideoClip> selectedClips,
  ) async {
    final videoEditor = ref.read(videoEditorProvider.notifier);
    final videoPublish = ref.read(videoPublishProvider.notifier);
    final String? keptDraftId;
    try {
      keptDraftId = await videoEditor.keepAutosaveAsDraft();
    } on AutosaveSessionChangedException {
      // Something else ended the session first, such as an account switch,
      // so it is no longer this tap's to replace.
      Log.info(
        'Stopped creating a video: the session it was keeping ended',
        name: _logName,
        category: LogCategory.video,
      );
      return false;
    } catch (_) {
      // The session is still autosaved; replacing it now could lose it.
      if (context.mounted && ModalRoute.of(context)?.isCurrent != false) {
        _showSnackBar(
          context,
          label: context.l10n.videoMetadataFailedToSaveSnackbar,
          error: true,
        );
      }
      rethrow;
    }
    if (!mounted ||
        !context.mounted ||
        ModalRoute.of(context)?.isCurrent == false) {
      if (keptDraftId != null) {
        await videoEditor.discardKeptDraft(keptDraftId);
      }
      return false;
    }
    await videoPublish.clearAll();
    if (!mounted) return false;

    final clipManagerNotifier = ref.read(clipManagerProvider.notifier);
    // Drop unreadable stills (deleted / zero-byte captures), then collapse
    // multiple stop-motion sets into one frames clip: the frame-first
    // editor edits a single frames list (the shape a recorder session
    // produces), so each set's stills line up on one timeline.
    final usableClips = [
      for (final clip in selectedClips) ?StopMotionFrameOps.sanitizedClip(clip),
    ];
    final merged = StopMotionFrameOps.mergeClips(usableClips);
    for (final clip in merged != null ? [merged] : usableClips) {
      clipManagerNotifier.insertClip(clipManagerNotifier.clips.length, clip);
    }
    return true;
  }

  /// Picks videos from the device gallery and adds those shot with the
  /// Divine camera back to the library, showing each one's check on
  /// [GalleryClipImportPage].
  ///
  /// While an import is still running, this reopens its page instead.
  Future<void> _importFromGallery(BuildContext context) async {
    final importCubit = context.read<GalleryClipImportCubit>();
    if (importCubit.state.isImporting) {
      await GalleryClipImportPage.open(context, importCubit);
      return;
    }

    final confirmed = await confirmGalleryClipImport(
      context,
      ref.read(sharedPreferencesProvider),
    );
    if (!confirmed || !context.mounted) return;

    final List<XFile> picked;
    try {
      picked = await ref.read(libraryVideoPickerProvider).pickMultiVideo();
    } catch (error, stackTrace) {
      Log.error(
        'Picking gallery videos for the clip library failed',
        name: _logName,
        category: LogCategory.ui,
        error: error,
        stackTrace: stackTrace,
      );
      return;
    }
    if (picked.isEmpty || !context.mounted) return;

    _detach(
      importCubit.importClips([for (final file in picked) file.path]),
      'import gallery clips into library',
    );
    await GalleryClipImportPage.open(context, importCubit);
  }

  /// Saves the selected [clips] to the device gallery, then clears the
  /// selection, as the move and delete actions do.
  Future<void> _saveToGallery(
    BuildContext context,
    ClipsLibraryBloc clipsBloc,
    List<DivineVideoClip> clips,
  ) async {
    final outcome = await saveClipsToGallery(context, clips);
    if (outcome == null || clipsBloc.isClosed) return;
    clipsBloc.add(const ClipsLibraryClearSelection());
  }

  void _exitLibrarySelectionMode(ClipsLibraryBloc clipsBloc) {
    clipsBloc.add(const ClipsLibraryExitSelectionMode());
  }

  void _softDeleteSelectedClips(ClipsLibraryBloc clipsBloc) {
    // No confirm dialog: the bloc soft-deletes to the trash bin and the
    // snackbar listener below surfaces an Undo affordance.
    clipsBloc.add(const ClipsLibraryDeleteSelected());
  }

  @override
  Widget build(BuildContext context) {
    final editorClips = widget.selectionMode
        ? widget.editorClips
        : ref.watch(clipManagerProvider.select((s) => s.clips));
    final publishState = ref.watch(
      videoPublishProvider.select((s) => s.publishState),
    );
    final isPreparing = publishState == VideoPublishState.preparing;

    final clipsBloc = context.read<ClipsLibraryBloc>();
    final isSavingToGallery = context.select(
      (ClipGallerySaveCubit cubit) => cubit.state.isSaving,
    );
    final isConvertingDraft = context.select(
      (DraftClipConversionCubit cubit) =>
          cubit.state == DraftClipConversionStatus.converting,
    );
    final isCheckingClips = context.select(
      (ImportedClipCheckCubit cubit) =>
          cubit.state == ImportedClipCheckStatus.checking,
    );
    final offersGalleryImport = _offersGalleryImport(
      selectionMode: widget.selectionMode,
    );

    // A chroma-key take recorded just before the library opened can still be
    // baking; when its keyed file lands, show that instead of the raw take.
    ref.listen(
      clipManagerProvider.select((s) => s.libraryRevision),
      (_, _) => clipsBloc.add(const ClipsLibraryClipsChanged()),
    );

    return MultiBlocListener(
      listeners: [
        BlocListener<DraftClipConversionCubit, DraftClipConversionStatus>(
          listenWhen: (_, curr) =>
              curr != DraftClipConversionStatus.idle &&
              curr != DraftClipConversionStatus.converting,
          listener: (context, status) {
            if (status == DraftClipConversionStatus.converted) {
              clipsBloc.add(const ClipsLibraryClipsChanged());
            }
            final l10n = context.l10n;
            _showSnackBar(
              context,
              label: switch (status) {
                DraftClipConversionStatus.converted =>
                  l10n.libraryDraftConvertedToClipSnackbar,
                DraftClipConversionStatus.overlaysUnavailable =>
                  l10n.libraryDraftConvertOverlaysUnavailable,
                DraftClipConversionStatus.lowStorage =>
                  l10n.publishErrorLowStorage,
                DraftClipConversionStatus.idle ||
                DraftClipConversionStatus.converting ||
                DraftClipConversionStatus.failed =>
                  l10n.libraryDraftConvertToClipFailedSnackbar,
              },
              error: status != DraftClipConversionStatus.converted,
            );
          },
        ),
        // The import outlives its page, so the grid follows it from here:
        // every clip that passes shows up as soon as it is added.
        if (offersGalleryImport)
          BlocListener<GalleryClipImportCubit, GalleryClipImportState>(
            listenWhen: (prev, curr) => curr.addedCount > prev.addedCount,
            listener: (context, state) =>
                clipsBloc.add(const ClipsLibraryClipsChanged()),
          ),
        BlocListener<ClipsLibraryBloc, ClipsLibraryState>(
          listenWhen: (prev, curr) =>
              _shouldAutoOpenSelectionMode &&
              !curr.didAutoOpenSelectionMode &&
              prev.selectedClipIds.isEmpty &&
              curr.selectedClipIds.isNotEmpty,
          listener: (context, state) {
            if (!mounted || state.isLibrarySelectionMode) return;
            context.read<ClipsLibraryBloc>().add(
              const ClipsLibraryAutoOpenSelectionMode(),
            );
          },
        ),
        BlocListener<ClipsLibraryBloc, ClipsLibraryState>(
          listenWhen: (prev, curr) =>
              curr.lastOrganizeResult != null &&
              prev.lastOrganizeResult != curr.lastOrganizeResult,
          listener: (context, state) {
            final result = state.lastOrganizeResult;
            if (result == null) return;
            final count = result.clipIds.length;
            final messenger = ScaffoldMessenger.of(context);

            final label = switch (result.action) {
              ClipsLibraryOrganizeAction.movedToCategory =>
                context.l10n.libraryClipsMovedToCategory(
                  count,
                  result.categoryName ?? '',
                ),
              ClipsLibraryOrganizeAction.removedFromCategory =>
                context.l10n.libraryClipsRemovedFromCategory(count),
              ClipsLibraryOrganizeAction.archived =>
                context.l10n.libraryClipsArchived(count),
              ClipsLibraryOrganizeAction.unarchived =>
                context.l10n.libraryClipsUnarchived(count),
            };

            // Archiving changes the clip's working status, and may also take
            // it out of its category, so offer one undo for both changes.
            final canUndo =
                result.action == ClipsLibraryOrganizeAction.archived;
            _showSnackBar(
              context,
              label: label,
              actionLabel: canUndo
                  ? context.l10n.libraryClipsDeletedUndoLabel
                  : null,
              onActionPressed: canUndo
                  ? () {
                      messenger.hideCurrentSnackBar();
                      if (clipsBloc.isClosed) return;
                      clipsBloc.add(
                        ClipsLibraryClipsArchiveChanged(
                          clipIds: result.clipIds,
                          archived: false,
                          // Undo puts back both halves: the clips leave the
                          // archive and return to the category the archive
                          // took them out of.
                          restoreCategoryIds: result.previousCategoryIds,
                        ),
                      );
                    }
                  : null,
            );
          },
        ),
        BlocListener<ClipsLibraryBloc, ClipsLibraryState>(
          listenWhen: (prev, curr) =>
              curr.lastDeletedCount != null &&
              prev.lastDeletedCount != curr.lastDeletedCount,
          listener: (context, state) {
            final count = state.lastDeletedCount;
            if (count == null) return;
            final deletedIds = state.lastDeletedClipIds;
            final messenger = ScaffoldMessenger.of(context);

            _showSnackBar(
              context,
              label: context.l10n.libraryClipsDeletedCount(count),
              actionLabel: deletedIds.isEmpty
                  ? null
                  : context.l10n.libraryClipsDeletedUndoLabel,
              onActionPressed: deletedIds.isEmpty
                  ? null
                  : () {
                      messenger.hideCurrentSnackBar();
                      // The delete snackbar is shown on the app-level
                      // ScaffoldMessenger, so it can outlive this screen. If
                      // the user navigated away the bloc is already closed —
                      // adding to it would throw. Undo is a no-op then.
                      if (clipsBloc.isClosed) return;
                      clipsBloc.add(ClipsLibraryRestoreClips(deletedIds));
                    },
            );
          },
        ),
      ],
      child: BlocBuilder<ClipsLibraryBloc, ClipsLibraryState>(
        builder: (context, clipsState) {
          final isClipsTabActive = _isClipsTabActive;
          final activeCategory = clipsState.activeCategory;
          final isLibrarySelectionMode = clipsState.isLibrarySelectionMode;
          final selectionLockedToCloseOnly = _isSelectionModeLockedToCloseOnly(
            clipsState,
          );
          final selectionEnabled = _isSelectionEnabled(clipsState);

          // Bulk move and delete run on this rather than the whole selection,
          // which can reach across filters into clips the grid is not showing.
          // Building a video is the exception — spanning categories is the
          // point of a selection that survives a filter switch.
          final visibleSelectedClipIds = clipsState.visibleSelectedClipIds;
          final hasVisibleSelection = visibleSelectedClipIds.isNotEmpty;
          // The create-video bar tracks the whole selection instead, so a
          // selection that outlived the filter it was made under still has
          // something on screen accounting for it. Without that the grid
          // shows no marked clip and the state is indistinguishable from
          // having selected nothing at all.
          final selectedCount = clipsState.selectedClipIds.length;
          final targetAspectRatio = clipsState.allowsMixedAspectRatios
              ? null
              : libraryTargetAspectRatioForSelection(
                  selectionMode: widget.selectionMode,
                  editorClips: editorClips,
                  clipsState: clipsState,
                );

          void createVideo() => _detach(
            _createVideoFromSelected(
              context,
              selectedClips: clipsState.selectedClips,
              clipsBloc: clipsBloc,
            ),
            'create video from selected library clips',
          );

          return Scaffold(
            backgroundColor: context.vineColors.surface,
            body: Stack(
              children: [
                Material(
                  color: context.vineColors.surface,
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        if (!widget.selectionMode)
                          LibraryToolbar(
                            isLibrarySelectionMode: isLibrarySelectionMode,
                            canExitSelectionMode: !selectionLockedToCloseOnly,
                            isClipsTabActive: isClipsTabActive,
                            onLeadingPressed: () {
                              if (isLibrarySelectionMode &&
                                  !selectionLockedToCloseOnly) {
                                _exitLibrarySelectionMode(clipsBloc);
                                return;
                              }
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go(VideoFeedPage.pathForIndex(0));
                              }
                            },
                            onOpenSortMenu: () => _detach(
                              _openSortMenu(
                                context,
                                clipsBloc,
                                clipsState.clipSort,
                              ),
                              'open library sort menu',
                            ),
                            onEnterSelectionMode: () => clipsBloc.add(
                              const ClipsLibraryEnterSelectionMode(),
                            ),
                            onImportFromGallery: offersGalleryImport
                                ? () => _detach(
                                    _importFromGallery(context),
                                    'open gallery clip import',
                                  )
                                : null,
                            isTrashFilterActive: clipsState.isShowingTrash,
                            onEmptyTrash: clipsState.trashedClips.isEmpty
                                ? null
                                : () => _detach(
                                    _confirmEmptyTrash(
                                      context,
                                      clipsBloc,
                                      trashedCount:
                                          clipsState.trashedClips.length,
                                    ),
                                    'empty library trash',
                                  ),
                            onManageActiveCategory: activeCategory == null
                                ? null
                                : () => _detach(
                                    ClipCategoryActions.runManageFlow(
                                      context: context,
                                      bloc: clipsBloc,
                                      category: activeCategory,
                                    ),
                                    'manage library category',
                                  ),
                            onSaveSelectedClips: hasVisibleSelection
                                ? () => _detach(
                                    _saveToGallery(
                                      context,
                                      clipsBloc,
                                      clipsState.visibleSelectedClips,
                                    ),
                                    'save selected library clips to gallery',
                                  )
                                : null,
                            onMoveSelectedClips: hasVisibleSelection
                                ? () => _detach(
                                    ClipCategoryActions.runMoveFlow(
                                      context: context,
                                      bloc: clipsBloc,
                                      clipIds: visibleSelectedClipIds,
                                    ),
                                    'move selected library clips',
                                  )
                                : null,
                            onDeleteSelectedClips: hasVisibleSelection
                                ? () => _softDeleteSelectedClips(clipsBloc)
                                : null,
                          ),
                        Expanded(
                          child: _LibraryContent(
                            key: _libraryContentKey,
                            tabs: _tabs,
                            tabController: tabController,
                            selectionMode: widget.selectionMode,
                            scrollController: widget.scrollController,
                            targetAspectRatio: targetAspectRatio,
                            selectionEnabled: selectionEnabled,
                            // Standalone library only: the recorder's library
                            // is for picking up clips, and a scheduled post is
                            // not something that session can use (#3538).
                            showScheduledSection:
                                widget.tabsMode == LibraryTabsMode.allTabs,
                            // Any pushed library can cover a live creation
                            // session, including an upload-failure action.
                            offersRecordReaction:
                                !widget.selectionMode &&
                                widget.tabsMode == LibraryTabsMode.allTabs &&
                                !_coversCreationSession(context),
                            onCreateVideo: createVideo,
                          ),
                        ),
                        _CreateVideoBar(
                          visible:
                              !widget.selectionMode &&
                              selectionEnabled &&
                              isClipsTabActive &&
                              selectedCount > 0,
                          selectedCount: selectedCount,
                          onPressed: createVideo,
                        ),
                      ],
                    ),
                  ),
                ),
                // Deleting is deliberately absent: a soft delete finishes in a
                // few frames, so the scrim only read as the screen flashing
                // black. Its feedback is the clips leaving the grid plus Undo.
                //
                // The scrims stop touches by painting over the library, but a
                // screen reader acts on nodes directly, so the library also
                // has to leave the semantics tree while one is up.
                if (isPreparing)
                  BlockSemantics(
                    child: _ProgressScrim(
                      label: context.l10n.libraryPreparingVideo,
                    ),
                  )
                else if (isConvertingDraft)
                  BlockSemantics(
                    child: _ProgressScrim(
                      label: context.l10n.libraryDraftConvertingToClip,
                    ),
                  )
                else if (isCheckingClips)
                  BlockSemantics(
                    child: _ProgressScrim(
                      label: context.l10n.libraryGalleryImportItemChecking,
                    ),
                  )
                else if (isSavingToGallery)
                  const BlockSemantics(child: _GallerySaveProgress()),
              ],
            ),
          );
        },
      ),
    );
  }
}

@visibleForTesting
double? libraryTargetAspectRatioForSelection({
  required bool selectionMode,
  required List<DivineVideoClip> editorClips,
  required ClipsLibraryState clipsState,
}) {
  if (selectionMode && editorClips.isNotEmpty) {
    return editorClips.first.targetAspectRatio.value;
  }

  final selectedClips = clipsState.selectedClips;
  if (selectedClips.isEmpty) return null;
  return selectedClips.first.targetAspectRatio.value;
}

class _LibraryContent extends StatelessWidget {
  const _LibraryContent({
    required this.showScheduledSection,
    required this.offersRecordReaction,
    required this.tabs,
    required this.tabController,
    required this.selectionMode,
    required this.selectionEnabled,
    required this.onCreateVideo,
    this.scrollController,
    this.targetAspectRatio,
    super.key,
  });

  /// Forwarded to [DraftsTab.showScheduledSection] (#3538).
  final bool showScheduledSection;

  /// Forwarded to [ClipsTab.offersRecordReaction].
  final bool offersRecordReaction;
  final List<_LibraryTab> tabs;
  final TabController tabController;
  final bool selectionMode;
  final bool selectionEnabled;
  final VoidCallback onCreateVideo;
  final ScrollController? scrollController;
  final double? targetAspectRatio;

  @override
  Widget build(BuildContext context) {
    final tabBackgroundColor = context.vineColors.surfaceContainerHigh;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!selectionMode) const SizedBox(height: 12),
        TabBar(
          controller: tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          padding: const EdgeInsetsDirectional.only(start: 16),
          indicatorColor: VineTheme.tabIndicatorGreen,
          indicatorWeight: 4,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: VineTheme.transparent,
          labelColor: context.vineColors.primaryText,
          unselectedLabelColor: context.vineColors.onSurfaceMuted,
          labelPadding: const EdgeInsets.symmetric(horizontal: 14),
          labelStyle: VineTheme.titleMediumFont(
            color: context.vineColors.primaryText,
          ),
          unselectedLabelStyle: VineTheme.titleMediumFont(
            color: context.vineColors.onSurfaceMuted,
          ),
          tabs: [
            for (final tab in tabs)
              Tab(
                text: switch (tab) {
                  _LibraryTab.drafts => context.l10n.libraryTabDrafts,
                  _LibraryTab.clips => context.l10n.libraryTabClips,
                  _LibraryTab.fromOthers => context.l10n.libraryTabFromOthers,
                  _LibraryTab.sounds => context.l10n.soundsTitle,
                  _LibraryTab.series => context.l10n.seriesShelfTitle,
                },
              ),
          ],
        ),
        if (!selectionMode) const SizedBox(height: 2),
        Expanded(
          child: selectionMode
              ? _SelectionBody(
                  scrollController: scrollController,
                  targetAspectRatio: targetAspectRatio,
                  onCreate: onCreateVideo,
                )
              : _TabBody(
                  selectionEnabled: selectionEnabled,
                  tabs: tabs,
                  tabController: tabController,
                  targetAspectRatio: targetAspectRatio,
                  backgroundColor: tabBackgroundColor,
                  showScheduledSection: showScheduledSection,
                  offersRecordReaction: offersRecordReaction,
                ),
        ),
      ],
    );

    // Selection mode renders inside a bottom sheet, which brings its own
    // surface and rounded corners. Skipping the shell here keeps the sheet's
    // colour showing through and stops the 32px corner radius from slicing
    // the top row of thumbnails.
    if (selectionMode) return content;

    // A Material rather than a ColoredBox: the tabs host ink-reactive rows
    // (draft tiles, clip cards), and an opaque box here would swallow their
    // splashes by painting over the Material further up the tree.
    return ClipRRect(
      borderRadius: const BorderRadius.all(
        Radius.circular(VineTheme.shellInnerCornerRadius),
      ),
      child: Material(color: tabBackgroundColor, child: content),
    );
  }
}

/// Covers the library while it works on a video, saying what it is doing.
class _ProgressScrim extends StatelessWidget {
  const _ProgressScrim({required this.label});

  /// What the library is busy with.
  final String label;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: VineTheme.scrim65,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            const ExcludeSemantics(
              child: DivineCircularProgressIndicator(
                color: VineTheme.vineGreen,
              ),
            ),
            Semantics(
              liveRegion: true,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: VineTheme.bodyMediumFont(
                  color: context.vineColors.primaryText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Covers the library while clips are saved to the gallery, saying how far
/// the save got, since signing and checking each clip can take a while.
class _GallerySaveProgress extends StatelessWidget {
  const _GallerySaveProgress();

  @override
  Widget build(BuildContext context) {
    final isSigning = context.select(
      (ClipGallerySaveCubit cubit) =>
          cubit.state.status == ClipGallerySaveStatus.signing,
    );
    final doneCount = context.select(
      (ClipGallerySaveCubit cubit) => cubit.state.doneCount,
    );
    final savingCount = context.select(
      (ClipGallerySaveCubit cubit) => cubit.state.savingCount,
    );
    final label = isSigning
        ? context.l10n.libraryGallerySaveSigning
        : context.l10n.libraryGallerySaveProgress(
            (doneCount + 1).clamp(1, savingCount),
            savingCount,
          );

    return Material(
      color: VineTheme.scrim65,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              // Not a fraction of the clips: one clip can take seconds, and
              // a ring that stands still at its start reads as stuck.
              const ExcludeSemantics(
                child: DivineCircularProgressIndicator(
                  color: VineTheme.vineGreen,
                ),
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: VineTheme.bodyMediumFont(
                    color: context.vineColors.primaryText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateVideoBar extends StatelessWidget {
  const _CreateVideoBar({
    required this.visible,
    required this.selectedCount,
    required this.onPressed,
  });

  final bool visible;

  /// How many clips the button would build the video from. Shown on the
  /// label because a selection can outlive the filter it was made under, so
  /// the grid alone does not always account for it.
  final int selectedCount;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 120),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SizeTransition(
          sizeFactor: animation,
          alignment: AlignmentDirectional.topStart,
          child: child,
        ),
      ),
      child: visible
          ? SafeArea(
              top: false,
              child: ColoredBox(
                color: context.vineColors.surface,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: DivineButton(
                    expanded: true,
                    label: context.l10n.libraryCreateVideo(selectedCount),
                    onPressed: onPressed,
                  ),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

/// Full-screen message when Library is opened on web (drafts/clips are device-local).
class _LibraryWebUnavailableScreen extends StatelessWidget {
  const _LibraryWebUnavailableScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.vineColors.surface,
      appBar: DiVineAppBar(
        title: context.l10n.profileMyLibraryLabel,
        // No background override: the default `nav` surface already matches
        // the scaffold's `surface` in both appearance modes, so the bar stays
        // flush with the page.
        surfaceTintColor: VineTheme.transparent,
        shape: Border(
          bottom: BorderSide(color: context.vineColors.outlineDisabled),
        ),
        showBackButton: true,
        onBackPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(VideoFeedPage.pathForIndex(0));
          }
        },
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 12,
            children: [
              Text(
                context.l10n.libraryWebUnavailableHeadline,
                textAlign: TextAlign.center,
                style: VineTheme.titleMediumFont(
                  color: context.vineColors.primaryText,
                ),
              ),
              Text(
                context.l10n.libraryWebUnavailableDescription,
                textAlign: TextAlign.center,
                style: VineTheme.bodyLargeFont(
                  color: context.vineColors.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The picker's clip grid with its confirm footer.
///
/// One grid for both clip tabs: it follows the bloc's scope, which the tab
/// bar sets. A second grid would attach the sheet's [scrollController] to two
/// scroll views at once.
class _SelectionBody extends StatelessWidget {
  const _SelectionBody({
    required this.onCreate,
    this.targetAspectRatio,
    this.scrollController,
  });

  final VoidCallback onCreate;
  final double? targetAspectRatio;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ClipsTab(
            targetAspectRatio: targetAspectRatio,
            showRecordButton: true,
            // Selection mode renders straight onto the bottom sheet's own
            // surface; the library shell below is not in the tree here.
            backgroundColor: context.vineColors.surface,
            scrollController: scrollController,
            gridTopPadding: 8,
          ),
        ),
        ClipSelectionFooter(onCreate: onCreate),
      ],
    );
  }
}

class _TabBody extends StatefulWidget {
  const _TabBody({
    required this.showScheduledSection,
    required this.offersRecordReaction,
    required this.tabController,
    required this.tabs,
    required this.selectionEnabled,
    required this.backgroundColor,
    this.targetAspectRatio,
  });

  final TabController tabController;
  final List<_LibraryTab> tabs;
  final bool selectionEnabled;
  final Color backgroundColor;

  /// Forwarded to [DraftsTab.showScheduledSection] (#3538).
  final bool showScheduledSection;

  /// Forwarded to [ClipsTab.offersRecordReaction].
  final bool offersRecordReaction;
  final double? targetAspectRatio;

  @override
  State<_TabBody> createState() => _TabBodyState();
}

class _TabBodyState extends State<_TabBody> {
  /// Whether the clips grid is being pinched right now.
  ///
  /// A pinch and a page swipe compete for the same pointers, and the swipe
  /// reads a two-finger spread as a horizontal drag. Suspending it for the
  /// duration of the pinch keeps the tabs still while the grid zooms.
  bool _isPinching = false;

  void _setPinching(bool active) {
    if (active == _isPinching || !mounted) return;

    void apply() {
      if (!mounted || active == _isPinching) return;
      setState(() => _isPinching = active);
    }

    switch (SchedulerBinding.instance.schedulerPhase) {
      case SchedulerPhase.idle:
      case SchedulerPhase.postFrameCallbacks:
        apply();
      case SchedulerPhase.transientCallbacks:
      case SchedulerPhase.midFrameMicrotasks:
      case SchedulerPhase.persistentCallbacks:
        WidgetsBinding.instance.addPostFrameCallback((_) => apply());
    }
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<PinchZoomNotification>(
      onNotification: (notification) {
        _setPinching(notification.active);
        return false;
      },
      child: TabBarView(
        controller: widget.tabController,
        physics: _isPinching ? const NeverScrollableScrollPhysics() : null,
        children: [
          for (final tab in widget.tabs)
            switch (tab) {
              _LibraryTab.drafts => DraftsTab(
                showRecordButton: false,
                showScheduledSection: widget.showScheduledSection,
              ),
              _LibraryTab.clips || _LibraryTab.fromOthers => ClipsTab(
                scope: tab.clipScope,
                selectionEnabled: widget.selectionEnabled,
                targetAspectRatio: widget.targetAspectRatio,
                showRecordButton: false,
                backgroundColor: widget.backgroundColor,
                showCategoryManagement: true,
                offersRecordReaction: widget.offersRecordReaction,
              ),
              _LibraryTab.sounds => const SoundsTab(),
              _LibraryTab.series => const SeriesTab(),
            },
        ],
      ),
    );
  }
}
