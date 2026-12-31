// ABOUTME: Bottom sheet of effect styles: the ones the user saved, to apply,
// ABOUTME: rename, delete and reorder, or to save the video's effects as a new
// ABOUTME: one (#11695), and below them the ready-made ones of the app and of
// ABOUTME: the effect catalog (#12855).

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/effect_catalog/effect_catalog_cubit.dart';
import 'package:openvine/blocs/video_editor/saved_effect_styles/saved_effect_styles_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/date_stamp.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/ready_made_effect_style.dart';
import 'package:openvine/models/video_editor/remote_effect_mix.dart';
import 'package:openvine/models/video_editor/saved_effect_style.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/saved_effect_style_repository_provider.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effects_bottom_bar.dart'
    show EffectStylePreview, videoEffectLabel;
import 'package:openvine/widgets/video_editor/timeline_editor/controls/saved_style_name_prompt.dart';

/// Shows the effect styles sheet; resolves with the style, saved or ready-made,
/// to put on the video in place of its effects, or `null` when dismissed
/// without choosing one.
///
/// [currentStyle] is the video's own effects, which "Save this video's
/// effects" stores; with none, there is nothing to save. [dateStamp] is when
/// the video was recorded, for the ready-made styles that show a date.
Future<EffectStyle?> showEffectStylesSheet(
  BuildContext context, {
  required EffectStyle currentStyle,
  DateStampDefaults? dateStamp,
}) {
  // The sheet opens above the editor, out of its providers' reach.
  final effectCatalog = context.read<EffectCatalogCubit>();
  return VineBottomSheet.show<EffectStyle>(
    context: context,
    title: Text(
      context.l10n.videoEditorEffectStylesTitle,
      style: VineTheme.titleMediumFont(color: context.vineColors.primaryText),
    ),
    buildScrollBody: (scrollController) => BlocProvider.value(
      value: effectCatalog,
      child: SavedEffectStylesSheetPage(
        currentStyle: currentStyle,
        dateStamp: dateStamp,
        scrollController: scrollController,
      ),
    ),
  );
}

/// The names of the effects of [style], in order, as one line.
String effectStyleSummary(BuildContext context, EffectStyle style) =>
    style.effects.map((e) => videoEffectLabel(context, e.type)).join(', ');

/// The localized name of the ready-made [style].
String readyMadeEffectStyleName(
  BuildContext context,
  ReadyMadeEffectStyle style,
) => switch (style) {
  .homeVideo => context.l10n.videoEditorEffectStyleHomeVideo,
  .silentMovie => context.l10n.videoEditorEffectStyleSilentMovie,
  .daydream => context.l10n.videoEditorEffectStyleDaydream,
  .summerEvening => context.l10n.videoEditorEffectStyleSummerEvening,
  .clubNight => context.l10n.videoEditorEffectStyleClubNight,
  .neonRain => context.l10n.videoEditorEffectStyleNeonRain,
  .hauntedNight => context.l10n.videoEditorEffectStyleHauntedNight,
  .comicAction => context.l10n.videoEditorEffectStyleComicAction,
};

/// Wires the sheet to the account's saved styles and to the picture the
/// ready-made ones are shown on.
///
/// Re-keyed on the repository so an account switch mid-sheet closes the
/// cubit that was reading the previous account's rows.
class SavedEffectStylesSheetPage extends ConsumerWidget {
  /// Creates the page.
  const SavedEffectStylesSheetPage({
    required this.currentStyle,
    this.dateStamp,
    this.scrollController,
    super.key,
  });

  /// The video's own effects, offered for saving.
  final EffectStyle currentStyle;

  /// When the video was recorded.
  final DateStampDefaults? dateStamp;

  /// Sheet-provided controller so drag-to-resize keeps working.
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(savedEffectStyleRepositoryProvider);
    final thumbnailPath = ref.watch(
      clipManagerProvider.select((s) => s.firstClipOrNull?.thumbnailPath),
    );
    return BlocProvider<SavedEffectStylesCubit>(
      key: ValueKey(repository),
      create: (_) {
        final cubit = SavedEffectStylesCubit(repository: repository);
        // Fire-and-forget by design: the load reports its outcome through
        // the cubit's status, and the sheet is already on screen.
        unawaited(cubit.load());
        return cubit;
      },
      child: SavedEffectStylesSheetView(
        currentStyle: currentStyle,
        thumbnailPath: thumbnailPath,
        dateStamp: dateStamp,
        scrollController: scrollController,
      ),
    );
  }
}

/// The sheet body: the save action and the saved styles — tap to apply, drag to
/// reorder, menu to rename or delete — and the ready-made styles below them.
@visibleForTesting
class SavedEffectStylesSheetView extends StatelessWidget {
  /// Creates the view.
  const SavedEffectStylesSheetView({
    required this.currentStyle,
    this.thumbnailPath,
    this.dateStamp,
    this.scrollController,
    super.key,
  });

  /// The video's own effects, offered for saving.
  final EffectStyle currentStyle;

  /// The picture of the video the ready-made styles are shown on.
  final String? thumbnailPath;

  /// When the video was recorded, which their date stamps show.
  final DateStampDefaults? dateStamp;

  /// Sheet-provided controller so drag-to-resize keeps working.
  final ScrollController? scrollController;

  Future<void> _saveCurrent(BuildContext context) async {
    final cubit = context.read<SavedEffectStylesCubit>();
    // The effects are what the creator recognises a look by, so their names
    // are the suggestion; one tap keeps it, typing replaces it.
    final name = await showSavedStyleNamePrompt(
      context,
      title: context.l10n.videoEditorCaptionsSavedStyleSaveTitle,
      confirmLabel: context.l10n.videoEditorCaptionsSavedStyleSaveAction,
      initialName: effectStyleSummary(context, currentStyle),
    );
    if (name == null || !context.mounted) return;
    await cubit.save(name: name, style: currentStyle);
  }

  Future<void> _manage(BuildContext context, SavedEffectStyle saved) async {
    final cubit = context.read<SavedEffectStylesCubit>();
    final choice = await _showManageSheet(context, saved);
    if (choice == null || !context.mounted) return;

    switch (choice) {
      case _ManageChoice.rename:
        final name = await showSavedStyleNamePrompt(
          context,
          title: context.l10n.videoEditorCaptionsSavedStyleRenameTitle,
          confirmLabel: context.l10n.videoEditorCaptionsSavedStyleRenameAction,
          initialName: saved.name,
        );
        if (name == null || !context.mounted) return;
        await cubit.rename(id: saved.id, name: name);
      case _ManageChoice.delete:
        final confirmed = await _confirmDelete(context, saved);
        if (!confirmed || !context.mounted) return;
        await cubit.delete(saved.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<SavedEffectStylesCubit, SavedEffectStylesState>(
      builder: (context, state) {
        final styles = state.styles;
        return ReorderableListView.builder(
          scrollController: scrollController,
          buildDefaultDragHandles: false,
          padding: EdgeInsets.only(
            bottom: 16 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          header: _SheetHeader(
            status: state.status,
            hasStyles: styles.isNotEmpty,
            hasEffects: !currentStyle.isEmpty,
            onSaveCurrent: () => _saveCurrent(context),
            onRetry: context.read<SavedEffectStylesCubit>().load,
          ),
          footer: _ReadyMadeStyles(
            thumbnailPath: thumbnailPath,
            dateStamp: dateStamp,
            onApply: (style) => Navigator.of(context).pop(style),
          ),
          itemCount: styles.length,
          onReorderItem: context.read<SavedEffectStylesCubit>().reorder,
          itemBuilder: (context, index) {
            final saved = styles[index];
            return _SavedStyleRow(
              key: ValueKey(saved.id),
              saved: saved,
              onTap: () => Navigator.of(context).pop(saved.style),
              onManage: () => _manage(context, saved),
              handle: ReorderableDragStartListener(
                index: index,
                child: Semantics(
                  label: l10n.videoEditorCaptionsSavedStyleReorderSemanticLabel(
                    saved.name,
                  ),
                  // A painted box, so the whole 48dp target takes the pointer
                  // even before the icon asset has decoded.
                  child: ColoredBox(
                    color: VineTheme.transparent,
                    child: SizedBox.square(
                      dimension: 48,
                      child: Center(
                        child: DivineIcon(
                          icon: DivineIconName.list,
                          color: context.vineColors.mutedText,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// The save action with what applying a style does, and the loading, failure
/// or empty note that stands in for the list while it has no rows to show.
class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.status,
    required this.hasStyles,
    required this.hasEffects,
    required this.onSaveCurrent,
    required this.onRetry,
  });

  final SavedEffectStylesStatus status;
  final bool hasStyles;
  final bool hasEffects;
  final VoidCallback onSaveCurrent;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              DivineButton(
                label: l10n.videoEditorEffectStylesSaveCurrent,
                leadingIcon: DivineIconName.bookmarkPlus,
                type: DivineButtonType.secondary,
                expanded: true,
                onPressed: hasEffects ? onSaveCurrent : null,
              ),
              Text(
                hasEffects
                    ? l10n.videoEditorEffectStylesApplyReplaces
                    : l10n.videoEditorEffectStylesNothingToSave,
                style: VineTheme.bodySmallFont(color: colors.secondaryText),
              ),
            ],
          ),
          if (!hasStyles)
            switch (status) {
              SavedEffectStylesStatus.initial ||
              SavedEffectStylesStatus.loading => Center(
                child: DivineCircularProgressIndicator(
                  semanticsLabel: l10n.commonLoading,
                ),
              ),
              SavedEffectStylesStatus.ready => Text(
                l10n.videoEditorEffectStylesEmpty,
                style: VineTheme.bodyMediumFont(color: colors.secondaryText),
              ),
              SavedEffectStylesStatus.failure => _LoadFailure(onRetry: onRetry),
            }
          else if (status == SavedEffectStylesStatus.failure)
            _LoadFailure(onRetry: onRetry),
        ],
      ),
    );
  }
}

/// The ready-made styles under their heading.
class _ReadyMadeStyles extends StatelessWidget {
  const _ReadyMadeStyles({
    required this.thumbnailPath,
    required this.dateStamp,
    required this.onApply,
  });

  final String? thumbnailPath;
  final DateStampDefaults? dateStamp;
  final ValueChanged<EffectStyle> onApply;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        Semantics(
          header: true,
          child: Text(
            context.l10n.videoEditorEffectStylesReadyMade,
            style: VineTheme.titleSmallFont(
              color: context.vineColors.primaryText,
            ),
          ),
        ),
        _ReadyMadeStyleGrid(
          thumbnailPath: thumbnailPath,
          dateStamp: dateStamp,
          onApply: onApply,
        ),
      ],
    ),
  );
}

/// A ready-made style with the name its tile shows.
typedef _NamedStyle = ({String name, EffectStyle style});

/// The [ReadyMadeEffectStyle]s, and behind them the mixes [catalog] offers
/// that this build can show.
List<_NamedStyle> _readyMadeStylesOf(
  BuildContext context,
  EffectCatalog? catalog,
) {
  final languageCode = Localizations.localeOf(context).languageCode;
  return [
    for (final style in ReadyMadeEffectStyle.values)
      (name: readyMadeEffectStyleName(context, style), style: style.style),
    if (catalog != null)
      for (final mix in catalog.listedMixes)
        if (effectStyleOfMix(mix, catalog) case final style?)
          (name: mix.nameIn(languageCode), style: style),
  ];
}

/// The ready-made styles, each shown on the video's own picture, four to
/// a row, or fewer where the longest word of a name needs the room.
class _ReadyMadeStyleGrid extends StatelessWidget {
  const _ReadyMadeStyleGrid({
    required this.thumbnailPath,
    required this.dateStamp,
    required this.onApply,
  });

  final String? thumbnailPath;
  final DateStampDefaults? dateStamp;
  final ValueChanged<EffectStyle> onApply;

  static const double _spacing = 8;

  /// The width of the longest word in the names, below which it would break.
  double _longestWordWidth(BuildContext context, List<_NamedStyle> styles) {
    final painter = TextPainter(
      text: TextSpan(
        text: [for (final style in styles) style.name].join('\n'),
        style: _ReadyMadeStyleTile.nameStyle(context),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
    )..layout();
    final width = painter.minIntrinsicWidth;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.select((EffectCatalogCubit c) => c.state.catalog);
    final styles = _readyMadeStylesOf(context, catalog);
    final minWidth = _longestWordWidth(context, styles);
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns =
            ((constraints.maxWidth + _spacing) / (minWidth + _spacing))
                .floor()
                .clamp(2, 4);
        final width =
            (constraints.maxWidth - _spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: _spacing,
          runSpacing: 12,
          children: [
            for (final (:name, :style) in styles)
              SizedBox(
                // A hair less, so rounding never pushes the last tile of a row
                // onto the next.
                width: width - 0.01,
                child: _ReadyMadeStyleTile(
                  name: name,
                  style: style,
                  thumbnailPath: thumbnailPath,
                  dateStamp: dateStamp,
                  onTap: () => onApply(style),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// One ready-made style: the video's picture in that style over its name.
class _ReadyMadeStyleTile extends StatelessWidget {
  const _ReadyMadeStyleTile({
    required this.name,
    required this.style,
    required this.thumbnailPath,
    required this.dateStamp,
    required this.onTap,
  });

  final String name;
  final EffectStyle style;
  final String? thumbnailPath;
  final DateStampDefaults? dateStamp;
  final VoidCallback onTap;

  /// How the name is set.
  static TextStyle nameStyle(BuildContext context) =>
      VineTheme.bodySmallFont(color: context.vineColors.onSurface);

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final path = thumbnailPath;
    return Semantics(
      button: true,
      label: context.l10n.videoEditorCaptionsSavedStyleApplySemanticLabel(name),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          spacing: 6,
          children: [
            AspectRatio(
              aspectRatio: 3 / 4,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: colors.outlineMuted, width: 2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: ColoredBox(
                    color: colors.surfaceContainer,
                    child: path == null || path.isEmpty
                        ? const SizedBox.expand()
                        : EffectStylePreview(
                            path: path,
                            style: style,
                            dateStamp: dateStamp,
                          ),
                  ),
                ),
              ),
            ),
            Text(
              name,
              textAlign: TextAlign.center,
              style: nameStyle(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadFailure extends StatelessWidget {
  const _LoadFailure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: Text(
            l10n.videoEditorCaptionsSavedStylesLoadFailed,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.secondaryText,
            ),
          ),
        ),
        DivineButton(
          label: l10n.commonRetry,
          type: DivineButtonType.secondary,
          size: DivineButtonSize.small,
          onPressed: onRetry,
        ),
      ],
    );
  }
}

/// One saved style: its name over the effects it holds, the rename/delete
/// menu, and the drag [handle]. Tapping the row applies it.
class _SavedStyleRow extends StatelessWidget {
  const _SavedStyleRow({
    required this.saved,
    required this.onTap,
    required this.onManage,
    required this.handle,
    super.key,
  });

  final SavedEffectStyle saved;
  final VoidCallback onTap;
  final VoidCallback onManage;
  final Widget handle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    // The drag proxy is painted in the overlay, outside the sheet's Material,
    // so the row brings its own for the ink.
    return Material(
      type: MaterialType.transparency,
      child: Row(
        children: [
          Expanded(
            // One button node: the name is in its label, so the visible name
            // is excluded and only the effects are read after it.
            child: MergeSemantics(
              child: Semantics(
                button: true,
                label: l10n.videoEditorCaptionsSavedStyleApplySemanticLabel(
                  saved.name,
                ),
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        ExcludeSemantics(
                          child: Text(
                            saved.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: VineTheme.bodyMediumFont(
                              color: colors.primaryText,
                            ),
                          ),
                        ),
                        Text(
                          effectStyleSummary(context, saved.style),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: VineTheme.bodySmallFont(
                            color: colors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DivineIconButton(
                  icon: DivineIconName.dotsThreeVertical,
                  type: DivineIconButtonType.ghostSecondary,
                  size: DivineIconButtonSize.small,
                  semanticLabel: l10n
                      .videoEditorCaptionsSavedStyleOptionsSemanticLabel(
                        saved.name,
                      ),
                  onPressed: onManage,
                ),
                handle,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// What the user picked in a saved style's menu.
enum _ManageChoice { rename, delete }

Future<_ManageChoice?> _showManageSheet(
  BuildContext context,
  SavedEffectStyle saved,
) async {
  _ManageChoice? choice;
  await VineBottomSheetActionMenu.show(
    context: context,
    title: Text(
      saved.name,
      style: VineTheme.titleMediumFont(color: context.vineColors.primaryText),
    ),
    options: [
      VineBottomSheetActionData(
        iconPath: DivineIconName.pencilSimple.assetPath,
        label: context.l10n.videoEditorCaptionsSavedStyleRenameAction,
        onTap: () => choice = _ManageChoice.rename,
      ),
      VineBottomSheetActionData(
        iconPath: DivineIconName.trash.assetPath,
        label: context.l10n.commonDelete,
        isDestructive: true,
        onTap: () => choice = _ManageChoice.delete,
      ),
    ],
  );
  return choice;
}

/// Confirms deleting [saved], spelling out that videos already using it are
/// unaffected.
Future<bool> _confirmDelete(
  BuildContext context,
  SavedEffectStyle saved,
) async {
  final navigator = Navigator.of(context);
  final confirmed = await VineBottomSheetPrompt.show<bool>(
    context: context,
    sticker: DivineStickerName.alert,
    title: context.l10n.videoEditorCaptionsSavedStyleDeleteConfirmTitle(
      saved.name,
    ),
    subtitle: context.l10n.videoEditorEffectStyleDeleteConfirmMessage,
    primaryButtonText: context.l10n.commonDelete,
    secondaryButtonText: context.l10n.commonCancel,
    onPrimaryPressed: () => navigator.pop(true),
    onSecondaryPressed: () => navigator.pop(false),
  );
  return confirmed ?? false;
}
