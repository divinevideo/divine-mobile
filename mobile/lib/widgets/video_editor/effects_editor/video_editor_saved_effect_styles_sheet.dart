// ABOUTME: Bottom sheet listing the combinations of effects the user saved:
// ABOUTME: apply one to the video, save the video's effects as one, rename,
// ABOUTME: delete, reorder (#11695).

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/saved_effect_styles/saved_effect_styles_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/saved_effect_style.dart';
import 'package:openvine/providers/saved_effect_style_repository_provider.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effects_bottom_bar.dart'
    show videoEffectLabel;
import 'package:openvine/widgets/video_editor/timeline_editor/controls/saved_style_name_prompt.dart';

/// Shows the saved effect styles sheet; resolves with the style to put on the
/// video in place of its effects, or `null` when dismissed without choosing
/// one.
///
/// [currentStyle] is the video's own effects, which "Save this video's
/// effects" stores; with none, there is nothing to save.
Future<EffectStyle?> showSavedEffectStylesSheet(
  BuildContext context, {
  required EffectStyle currentStyle,
}) {
  return VineBottomSheet.show<EffectStyle>(
    context: context,
    title: Text(
      context.l10n.videoEditorCaptionsSavedStylesTitle,
      style: VineTheme.titleMediumFont(color: context.vineColors.primaryText),
    ),
    buildScrollBody: (scrollController) => SavedEffectStylesSheetPage(
      currentStyle: currentStyle,
      scrollController: scrollController,
    ),
  );
}

/// The names of the effects of [style], in order, as one line.
String effectStyleSummary(BuildContext context, EffectStyle style) =>
    style.effects.map((e) => videoEffectLabel(context, e.type)).join(', ');

/// Wires the sheet to the account's saved styles.
///
/// Re-keyed on the repository so an account switch mid-sheet closes the
/// cubit that was reading the previous account's rows.
class SavedEffectStylesSheetPage extends ConsumerWidget {
  /// Creates the page.
  const SavedEffectStylesSheetPage({
    required this.currentStyle,
    this.scrollController,
    super.key,
  });

  /// The video's own effects, offered for saving.
  final EffectStyle currentStyle;

  /// Sheet-provided controller so drag-to-resize keeps working.
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(savedEffectStyleRepositoryProvider);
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
        scrollController: scrollController,
      ),
    );
  }
}

/// The sheet body: the save action and the saved styles — tap to apply, drag
/// to reorder, menu to rename or delete.
@visibleForTesting
class SavedEffectStylesSheetView extends StatelessWidget {
  /// Creates the view.
  const SavedEffectStylesSheetView({
    required this.currentStyle,
    this.scrollController,
    super.key,
  });

  /// The video's own effects, offered for saving.
  final EffectStyle currentStyle;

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
