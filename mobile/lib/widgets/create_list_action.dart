// ABOUTME: What a "create a list" button does: asks for video or people list,
// ABOUTME: then opens the matching form. Shared by the profile and Explore.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/features/people_lists/bloc/people_lists_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/routes/lists_routes.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_sheet.dart';
import 'package:unified_logger/unified_logger.dart';

enum _NewListType { video, people }

/// Gives the button [builder] makes the action of creating a list.
///
/// The action asks for the type of list first, unless only one can be created.
class CreateListAction extends ConsumerWidget {
  /// Creates the action for the button [builder] makes.
  const CreateListAction({required this.builder, super.key});

  /// Builds the button. Its callback is null while no list can be created.
  final Widget Function(BuildContext context, VoidCallback? onCreate) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watched so the types follow the service after a reload.
    ref.watch(curatedListsStateProvider);
    final service = ref.read(curatedListsStateProvider.notifier).service;
    final peopleAvailable = context.select(
      (PeopleListsBloc bloc) => bloc.state.activeOwnerPubkey != null,
    );
    final types = [
      if (!(service?.recoveryNeedsRepair ?? false)) _NewListType.video,
      if (peopleAvailable) _NewListType.people,
    ];
    return builder(
      context,
      types.isEmpty
          ? null
          : () => runDetached(
              _createList(context, types),
              'open list creation',
              logName: 'CreateListAction',
              category: LogCategory.ui,
            ),
    );
  }

  Future<void> _createList(
    BuildContext context,
    List<_NewListType> types,
  ) async {
    // The button can be gone by the time a type is picked: Explore rebuilds its
    // gallery whenever a block or an account changes.
    final outlasting = Navigator.of(context, rootNavigator: true).context;
    final type = types.length == 1 ? types.single : await _pickType(context);
    if (type == null || !outlasting.mounted) return;
    final opener = context.mounted ? context : outlasting;
    switch (type) {
      case _NewListType.video:
        await showListInfoSheet(opener);
      case _NewListType.people:
        await const CreatePeopleListRouteData().push<void>(opener);
    }
  }

  Future<_NewListType?> _pickType(BuildContext context) async {
    final l10n = context.l10n;
    final picked = await context.showVideoPausingSelectionMenu(
      title: Text(l10n.listTypeSheetTitle),
      options: [
        VineBottomSheetSelectionOptionData(
          label: l10n.listTypeVideoList,
          value: _NewListType.video.name,
          leadingIcon: DivineIconName.play,
        ),
        VineBottomSheetSelectionOptionData(
          label: l10n.listTypePeopleList,
          value: _NewListType.people.name,
          leadingIcon: DivineIconName.users,
        ),
      ],
    );
    return _NewListType.values.asNameMap()[picked];
  }
}
