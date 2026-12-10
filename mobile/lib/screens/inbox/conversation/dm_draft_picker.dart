// ABOUTME: Lets the DM composer pick one of the person's drafts to send as an
// ABOUTME: editable project, behind a provider so the composer can be tested.

import 'package:divine_ui/divine_ui.dart';
import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/drafts_library/drafts_library_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/draft_summary.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/widgets/library/drafts_tab.dart';
import 'package:openvine/widgets/library/empty_library_state.dart';

/// Lets the person pick one of their drafts, resolving to it, or to null
/// when they close the list.
typedef DmDraftPicker = Future<DraftSummary?> Function(
  BuildContext context,
  WidgetRef ref,
);

/// The composer's draft picker.
///
/// A provider for the same reason as `dmClipPickerProvider`: widget tests of
/// the composer check the hand-off with a fake instead of driving the drafts
/// sheet.
final dmDraftPickerProvider = Provider<DmDraftPicker>(
  (_) => showDmDraftPicker,
);

/// Lists the drafts that can be sent and closes on the one picked, which then
/// waits in the message field until the person sends it.
Future<DraftSummary?> showDmDraftPicker(BuildContext context, WidgetRef ref) {
  final draftStorageService = ref.read(draftStorageServiceProvider);
  final database = ref.read(databaseProvider);
  return VineBottomSheet.show<DraftSummary>(
    context: context,
    minChildSize: VineTheme.bottomSheetDismissFloor,
    title: Text(context.l10n.dmDraftPickerTitle),
    contentWrapper: (_, child) => BlocProvider(
      create: (_) => DraftsLibraryBloc(
        draftStorageService: draftStorageService,
        onlyShareable: true,
        changes: database
            .tableUpdates(TableUpdateQuery.onTable(database.drafts))
            .map((_) {}),
      )..add(const DraftsLibraryLoadRequested()),
      child: child,
    ),
    buildScrollBody: (scrollController) => DmDraftPickerList(
      scrollController: scrollController,
      onSelected: (listContext, draft) => Navigator.of(listContext).pop(draft),
    ),
  );
}

/// The drafts the composer can send, from the [DraftsLibraryBloc] above it.
///
/// Calls [onSelected] with the list's own context, which belongs to the
/// sheet, so the sheet can close on the pick.
class DmDraftPickerList extends StatelessWidget {
  /// Creates the list of drafts to pick from.
  @visibleForTesting
  const DmDraftPickerList({
    required this.scrollController,
    required this.onSelected,
    super.key,
  });

  /// The sheet's scroll controller, so dragging the list resizes the sheet.
  final ScrollController scrollController;

  /// Called with the draft the person picks.
  final void Function(BuildContext context, DraftSummary draft) onSelected;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DraftsLibraryBloc>().state;
    return switch (state) {
      DraftsLibraryInitial() || DraftsLibraryLoading() => Center(
        child: DivineCircularProgressIndicator(
          color: context.vineColors.accentPositive,
        ),
      ),
      DraftsLibraryError() => _DraftsLoadError(
        scrollController: scrollController,
      ),
      DraftsLibraryLoaded(:final drafts) ||
      DraftsLibraryDraftDuplicated(:final drafts) ||
      DraftsLibraryDuplicateFailed(:final drafts) ||
      DraftsLibraryDraftDeleted(:final drafts) ||
      DraftsLibraryDeleteFailed(:final drafts) =>
        drafts.isEmpty
            ? EmptyLibraryState(
                scrollController: scrollController,
                showRecordButton: false,
                icon: DivineIconName.videoDraft,
                title: context.l10n.libraryNoDraftsYetTitle,
                subtitle: context.l10n.libraryNoDraftsYetSubtitle,
              )
            // The sheet paints its background above the nearest Material, so
            // the tiles get their own for their ink.
            : Material(
                type: MaterialType.transparency,
                child: ListView.builder(
                  controller: scrollController,
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: drafts.length,
                  itemBuilder: (_, index) {
                    final draft = drafts[index];
                    return DraftListTile(
                      draft: draft,
                      onTap: () => onSelected(context, draft),
                    );
                  },
                ),
              ),
    };
  }
}

/// Says the drafts could not be read and offers to try again.
class _DraftsLoadError extends StatelessWidget {
  const _DraftsLoadError({required this.scrollController});

  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        children: [
          Text(
            context.l10n.libraryCouldNotLoadDrafts,
            textAlign: TextAlign.center,
            style: VineTheme.titleMediumFont(
              color: context.vineColors.primaryText,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            context.l10n.libraryOpenErrorDescription,
            textAlign: TextAlign.center,
            style: VineTheme.bodyLargeFont(
              color: context.vineColors.secondaryText,
            ),
          ),
          const SizedBox(height: 24),
          DivineButton(
            label: context.l10n.searchTryAgain,
            type: DivineButtonType.secondary,
            onPressed: () => context.read<DraftsLibraryBloc>().add(
              const DraftsLibraryLoadRequested(),
            ),
          ),
        ],
      ),
    );
  }
}
