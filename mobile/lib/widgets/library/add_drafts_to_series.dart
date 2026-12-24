// ABOUTME: Pick a series from one Library draft, or pick several drafts from
// ABOUTME: a series. Both paths save the choice, and the series' episode tags,
// ABOUTME: locally until each post goes out.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/drafts_library/drafts_library_bloc.dart';
import 'package:openvine/blocs/video_series_picker/video_series_picker_cubit.dart';
import 'package:openvine/extensions/modal_pop_extension.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/draft_summary.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/providers/curated_list_editor_session_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/widgets/library/draft_list_tile.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_check_button.dart';
import 'package:openvine/widgets/video_metadata/series_picker/show_video_series_picker_sheet.dart';
import 'package:unified_logger/unified_logger.dart';

/// Opens the same series picker used in the editor for one standalone draft.
Future<void> showSeriesForDraft(
  BuildContext context,
  WidgetRef ref,
  DraftSummary draft,
  String owner,
) => _pickAndSave(context, ref, owner, draft: draft);

/// Opens a multiple-choice picker from the Library's Series tab.
Future<void> showAddDraftsToSeries(
  BuildContext context,
  WidgetRef ref,
  CuratedList series,
) => _pickAndSave(context, ref, series.pubkey, target: series);

Future<void> _pickAndSave(
  BuildContext context,
  WidgetRef ref,
  String? owner, {
  DraftSummary? draft,
  CuratedList? target,
}) async {
  final session = ref.read(curatedListEditorSessionProvider);
  if (owner == null ||
      owner.isEmpty ||
      session.currentOwnerPubkey != owner ||
      !ref.read(canPostIntoSeriesProvider)) {
    return;
  }
  final library = context.read<DraftsLibraryBloc>();
  final l10n = context.l10n;
  final lists = ref.listenManual(curatedListsStateProvider, (_, _) {});
  final service = session.service;
  final picker = VideoSeriesPickerCubit(service: service, ownerPubkey: owner);
  bool active() =>
      context.mounted &&
      !library.isClosed &&
      session.currentOwnerPubkey == owner &&
      service != null &&
      service.isCurrentSession &&
      session.service == service &&
      ref.read(canPostIntoSeriesProvider);

  void report(String message, {bool error = false}) {
    if (!context.mounted || session.currentOwnerPubkey != owner) return;
    ScaffoldMessenger.of(context).showSnackBar(
      DivineSnackbarContainer.snackBar(message, error: error),
    );
  }

  try {
    final Set<String> ids;
    final VideoSeriesSelection selection;
    if (draft != null) {
      final result = await showVideoSeriesPickerSheet(
        context,
        cubit: picker,
        current: null,
        isScheduled: draft.hasPostTime,
      );
      final chosen = result?.selection;
      if (chosen == null) return;
      selection = chosen;
      ids = {draft.id};
    } else {
      final series = target!;
      final drafts = await library.loadSeriesCandidates(owner);
      if (!context.mounted ||
          !active() ||
          ModalRoute.isCurrentOf(context) != true) {
        return;
      }
      if (drafts.isEmpty) {
        report(l10n.libraryNoDraftsForSeries);
        return;
      }
      final chosen = await _pickDrafts(context, series.name, drafts);
      if (chosen == null || chosen.isEmpty) return;
      ids = chosen;
      selection = ExistingVideoSeries(
        VideoSeriesPickerState.coordinateOf(series),
        name: series.name,
      );
    }

    if (!active()) return;
    // The tags the series gives its new episodes, or null when the series
    // picked is gone.
    final episodeTags = switch (selection) {
      ExistingVideoSeries(:final coordinate) =>
        picker.state.seriesAt(coordinate)?.tags,
      NewVideoSeries(:final tags) => tags,
    };
    final saved =
        episodeTags != null &&
        ref.read(videoPublishProvider).publishState != .preparing &&
        await library.addToSeries(
          owner: owner,
          ids: ids,
          series: selection,
          episodeTags:
              ref.read(isFeatureEnabledProvider(FeatureFlag.seriesEpisodeTags))
              ? episodeTags
              : const [],
        );
    report(
      saved
          ? l10n.uploadFailureSheetSavedToDraftsSnackbar
          : l10n.commonSomethingWentWrong,
      error: !saved,
    );
  } on Object catch (error, stack) {
    Log.error(
      'Could not add drafts to a series',
      name: 'DraftsLibrary',
      category: LogCategory.video,
      error: error,
      stackTrace: stack,
    );
    report(l10n.commonSomethingWentWrong, error: true);
  } finally {
    lists.close();
    await picker.close();
  }
}

class _DraftSelection extends Cubit<Set<String>> {
  _DraftSelection() : super(const {});
  void toggle(String id) {
    final next = {...state};
    if (!next.add(id)) next.remove(id);
    emit(next);
  }
}

Future<Set<String>?> _pickDrafts(
  BuildContext context,
  String name,
  List<DraftSummary> drafts,
) => context.showVideoPausingVineBottomSheet<Set<String>>(
  title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
  contentWrapper: (_, sheet) => BlocProvider(
    create: (_) => _DraftSelection(),
    child: sheet,
  ),
  leading: Builder(
    builder: (context) => DivineIconButton(
      icon: DivineIconName.x,
      type: DivineIconButtonType.secondary,
      size: DivineIconButtonSize.small,
      semanticLabel: context.l10n.commonClose,
      onPressed: () => context.popModalIfMounted(),
    ),
  ),
  trailing: BlocBuilder<_DraftSelection, Set<String>>(
    builder: (context, ids) => ListInfoCheckButton(
      semanticLabel: context.l10n.librarySeriesAddDrafts,
      isSaving: false,
      onPressed: ids.isEmpty ? null : () => context.popModalIfMounted(ids),
    ),
  ),
  buildScrollBody: (controller) => Material(
    type: MaterialType.transparency,
    child: ListView.builder(
      controller: controller,
      itemCount: drafts.length,
      itemBuilder: (context, index) {
        final draft = drafts[index];
        return BlocSelector<_DraftSelection, Set<String>, bool>(
          selector: (ids) => ids.contains(draft.id),
          builder: (context, selected) => Semantics(
            checked: selected,
            child: DraftListTile(
              draft: draft,
              onTap: () => context.read<_DraftSelection>().toggle(draft.id),
              trailing: DivineSpriteCheckbox(
                state: selected ? .selected : .unselected,
              ),
            ),
          ),
        );
      },
    ),
  ),
);
