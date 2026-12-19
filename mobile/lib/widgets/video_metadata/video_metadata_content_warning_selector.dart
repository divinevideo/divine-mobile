// ABOUTME: Widget for selecting NIP-32 content warning labels on videos
// ABOUTME: Multi-select bottom sheet with checkboxes for all ContentLabel values

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/l10n/localized_content_label_name.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_selection_tile.dart';

/// Widget for selecting content warning labels on a video.
///
/// Displays the currently selected content warnings and opens
/// a multi-select bottom sheet with all available options when tapped.
class VideoMetadataContentWarningSelector extends ConsumerWidget {
  /// Creates a video content warning selector.
  const VideoMetadataContentWarningSelector({super.key});

  /// Opens the multi-select bottom sheet for content warnings.
  Future<void> _selectContentWarnings(
    BuildContext context,
    WidgetRef ref,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();

    final state = ref.read(videoEditorProvider);
    final clipManager = ref.read(clipManagerProvider);

    final result = await VineBottomSheet.show<Set<ContentLabel>>(
      context: context,
      maxChildSize: 1,
      initialChildSize: 0.9,
      minChildSize: VineTheme.bottomSheetDismissFloor,
      showHeader: false,
      showDragHandle: false,
      buildScrollBody: (scrollController) => _ContentWarningMultiSelect(
        selected: state.contentWarnings,
        requiredByEdit: state.editContentWarnings(
          clipManager.clips,
          maxOutputDuration: clipManager.maxOutputDuration,
        ),
        requiredByMeasurement: state.measuredContentWarnings,
        scrollController: scrollController,
      ),
    );

    if (result != null && context.mounted) {
      ref.read(videoEditorProvider.notifier).setContentWarnings(result);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clips = ref.watch(clipManagerProvider.select((state) => state.clips));
    final maxOutputDuration = ref.watch(
      clipManagerProvider.select((state) => state.maxOutputDuration),
    );
    final warnings = ref.watch(
      videoEditorProvider.select(
        (state) => state.effectiveContentWarningsWith(
          clips,
          maxOutputDuration: maxOutputDuration,
        ),
      ),
    );

    final isSet = warnings.isNotEmpty;
    final displayText = isSet
        ? warnings
              .map((label) => localizedContentLabelName(context.l10n, label))
              .join(', ')
        : '';

    return VideoMetadataSelectionTile(
      onTap: () => _selectContentWarnings(context, ref),
      semanticsLabel:
          context.l10n.videoMetadataSelectContentWarningsSemanticLabel,
      labelText: context.l10n.videoMetadataContentWarningLabel,
      value: displayText,
    );
  }
}

/// Multi-select bottom sheet for choosing content warning labels.
///
/// Pops the creator's own picks only. Labels in [requiredByEdit] or
/// [requiredByMeasurement] show as checked and cannot be turned off; they are
/// added at publish time.
class _ContentWarningMultiSelect extends StatefulWidget {
  const _ContentWarningMultiSelect({
    required this.selected,
    required this.requiredByEdit,
    required this.requiredByMeasurement,
    required this.scrollController,
  });

  final Set<ContentLabel> selected;

  /// Labels the video's effects and flash transitions make mandatory.
  final Set<ContentLabel> requiredByEdit;

  /// Labels the measurement of the final render makes mandatory.
  final Set<ContentLabel> requiredByMeasurement;

  final ScrollController scrollController;

  @override
  State<_ContentWarningMultiSelect> createState() =>
      _ContentWarningMultiSelectState();
}

class _ContentWarningMultiSelectState
    extends State<_ContentWarningMultiSelect> {
  late Set<ContentLabel> _selected;

  @override
  void initState() {
    super.initState();
    _selected = Set.of(widget.selected);
  }

  void _toggle(ContentLabel label) {
    setState(() {
      if (_selected.contains(label)) {
        _selected.remove(label);
      } else {
        _selected.add(label);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        VineBottomSheetHeader(
          showDivider: false,
          leadingAction: DivineIconButton(
            icon: .x,
            type: .secondary,
            size: .small,
            semanticLabel: context
                .l10n
                .videoMetadataContentWarningsPickerCancelSemanticLabel,
            onPressed: context.pop,
          ),
          title: const _ContentWarningHeaderTitle(),
          trailingAction: DivineIconButton(
            icon: .check,
            size: .small,
            semanticLabel: context
                .l10n
                .videoMetadataContentWarningsPickerConfirmSemanticLabel,
            onPressed: () => context.pop(_selected),
          ),
        ),
        Divider(
          height: 0,
          thickness: 0,
          color: context.vineColors.surfaceContainer,
        ),
        Expanded(
          child: ListView.separated(
            padding: EdgeInsets.only(
              bottom: MediaQuery.paddingOf(context).bottom,
            ),
            controller: widget.scrollController,
            itemCount: ContentLabel.values.length,
            separatorBuilder: (_, _) => Divider(
              height: 0,
              thickness: 0,
              color: context.vineColors.surfaceContainer,
            ),
            itemBuilder: (_, index) {
              final label = ContentLabel.values[index];
              // A flashing effect or flash transition is the reason the
              // creator can act on, so it is named first.
              final requiredReason = widget.requiredByEdit.contains(label)
                  ? context.l10n.videoMetadataContentWarningRequiredByEffect
                  : widget.requiredByMeasurement.contains(label)
                  ? context.l10n.videoMetadataContentWarningRequiredByFlashing
                  : null;
              return _ContentLabelTile(
                label: label,
                isChecked: requiredReason != null || _selected.contains(label),
                requiredReason: requiredReason,
                onTap: () => _toggle(label),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ContentWarningHeaderTitle extends StatelessWidget {
  const _ContentWarningHeaderTitle();

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 6,
      children: [
        Text(context.l10n.videoMetadataContentWarnings),
        Text(
          context.l10n.videoMetadataContentWarningSelectAllThatApply,
          style: VineTheme.bodySmallFont(
            color: context.vineColors.secondaryText,
          ),
        ),
      ],
    );
  }
}

class _ContentLabelTile extends StatelessWidget {
  const _ContentLabelTile({
    required this.label,
    required this.isChecked,
    required this.requiredReason,
    required this.onTap,
  });

  final ContentLabel label;
  final bool isChecked;

  /// Why the video makes this label mandatory, which locks it on, or null
  /// while the creator may turn it off.
  final String? requiredReason;

  bool get isRequired => requiredReason != null;

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // The sprite checkbox carries no semantics of its own, so merge the label,
    // the tap action and the checked flag into one node — screen readers
    // announce e.g. "Nudity, checkbox, not checked".
    return MergeSemantics(
      child: Semantics(
        checked: isChecked,
        // Only a locked row says it cannot be changed; the others keep their
        // usual checkbox announcement.
        enabled: isRequired ? false : null,
        child: Material(
          color: isChecked
              ? context.vineColors.surfaceContainer
              : VineTheme.transparent,
          child: InkWell(
            onTap: isRequired ? null : onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 64),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              child: Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: .min,
                      crossAxisAlignment: .start,
                      spacing: 2,
                      children: [
                        Text(
                          localizedContentLabelName(context.l10n, label),
                          style: VineTheme.titleMediumFont(
                            color: context.vineColors.onSurface,
                          ),
                        ),
                        if (requiredReason case final reason?)
                          Text(
                            reason,
                            style: VineTheme.bodySmallFont(
                              color: context.vineColors.secondaryText,
                            ),
                          ),
                      ],
                    ),
                  ),
                  DivineSpriteCheckbox(
                    state: isChecked ? .selected : .unselected,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
