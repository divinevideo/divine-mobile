// ABOUTME: The confirmation every destructive Storage action asks first: a
// ABOUTME: title, optional explanation and detail, then Cancel and confirm.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/storage/storage_cubit.dart';
import 'package:openvine/l10n/l10n.dart';

/// Asks before a Storage action deletes anything. Resolves to true only when
/// the user confirmed.
///
/// [detail] renders under [message] and can read [cubit]: the sheet is a
/// sibling route, so it does not inherit the page's provider. [destructive]
/// colours the confirm button as a warning; leave it off for an action that
/// cannot lose the user's work.
Future<bool> confirmStorageAction(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required StorageCubit cubit,
  String? message,
  Widget? detail,
  bool destructive = true,
}) async {
  final colors = context.vineColors;
  final cancelLabel = context.l10n.settingsCancel;
  final navigator = Navigator.of(context);
  final confirmed = await VineBottomSheet.show<bool>(
    context: context,
    scrollable: false,
    contentTitle: title,
    contentWrapper: (_, child) =>
        BlocProvider<StorageCubit>.value(value: cubit, child: child),
    children: [
      if (message != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(
            message,
            style: VineTheme.bodyMediumFont(color: colors.mutedText),
          ),
        ),
      if (detail != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: detail,
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Row(
          spacing: 16,
          children: [
            Expanded(
              child: DivineButton(
                label: cancelLabel,
                type: DivineButtonType.secondary,
                expanded: true,
                onPressed: () => navigator.pop(false),
              ),
            ),
            Expanded(
              child: DivineButton(
                label: confirmLabel,
                type: destructive
                    ? DivineButtonType.error
                    : DivineButtonType.primary,
                expanded: true,
                onPressed: () => navigator.pop(true),
              ),
            ),
          ],
        ),
      ),
    ],
  );
  return confirmed ?? false;
}

/// Asks before deleting the clips whose video file is gone, then deletes them.
Future<void> confirmRemoveBrokenClips(BuildContext context) async {
  final l10n = context.l10n;
  final cubit = context.read<StorageCubit>();
  final confirmed = await confirmStorageAction(
    context,
    title: l10n.settingsStorageRemoveBrokenConfirmTitle,
    confirmLabel: l10n.commonDelete,
    cubit: cubit,
  );
  if (confirmed) await cubit.removeBrokenClips();
}
