// ABOUTME: Lets the DM composer send one of the person's drafts as an editable
// ABOUTME: project, behind a provider so the attach menu can be tested.

import 'package:divine_ui/divine_ui.dart';
import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:openvine/blocs/drafts_library/drafts_library_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/draft_summary.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/widgets/library/draft_dm_share_sheet.dart';
import 'package:openvine/widgets/library/drafts_tab.dart';
import 'package:openvine/widgets/library/empty_library_state.dart';

/// Lets the person pick one of their drafts and send it to [recipientPubkey],
/// the other person in the conversation the composer belongs to.
typedef DmDraftPicker = Future<void> Function(
  BuildContext context,
  WidgetRef ref, {
  required String recipientPubkey,
  required String recipientName,
});

/// The composer's draft picker.
///
/// A provider for the same reason as `dmClipPickerProvider`: widget tests of
/// the attach menu check the hand-off with a fake instead of driving the
/// drafts sheet and the export behind it.
final dmDraftPickerProvider = Provider<DmDraftPicker>(
  (_) => showDmDraftPicker,
);

/// Lists the drafts that can be sent; picking one asks to confirm what is
/// shared, as sharing from the library does, and queues it for
/// [recipientPubkey].
///
/// The list stays open behind the confirmation, so cancelling returns to it;
/// it closes once the draft is queued, which puts its bubble in the chat.
Future<void> showDmDraftPicker(
  BuildContext context,
  WidgetRef ref, {
  required String recipientPubkey,
  required String recipientName,
}) => runDraftDmShareSession(context, ref, (owner, ownsSession) async {
  if (pubkeysEqual(owner, recipientPubkey)) return;

  final draftStorageService = ref.read(draftStorageServiceProvider);
  final database = ref.read(databaseProvider);
  await VineBottomSheet.show<void>(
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
      onSelected: (listContext, draft) async {
        final conversationId = await confirmDraftDmShare(
          listContext,
          ref,
          draftId: draft.id,
          senderPubkey: owner,
          recipientPubkey: recipientPubkey,
          recipientName: recipientName,
          ownsSession: () => listContext.mounted && ownsSession(),
        );
        if (conversationId == null || !listContext.mounted) return;
        Navigator.of(listContext).pop();
      },
    ),
  );
});

/// The drafts the composer can send, from the [DraftsLibraryBloc] above it.
///
/// Calls [onSelected] with its own context, which can read that bloc, so the
/// confirmation can load the picked draft through it.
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
  final Future<void> Function(BuildContext context, DraftSummary draft)
  onSelected;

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
                      // The list's context, not the item's: a reload while
                      // the confirmation is open replaces the item.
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
