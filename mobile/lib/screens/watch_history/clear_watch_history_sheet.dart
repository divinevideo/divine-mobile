// ABOUTME: Confirmation bottom sheet shown before the watch history is cleared.
// ABOUTME: Says what else changes, because feeds use the same history.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';

/// Asks before the watch history is deleted. Resolves to true only when the
/// viewer confirmed.
Future<bool> confirmClearWatchHistory(BuildContext context) async {
  final l10n = context.l10n;
  final navigator = Navigator.of(context, rootNavigator: true);
  final confirmed = await VineBottomSheet.show<bool>(
    context: context,
    scrollable: false,
    contentTitle: l10n.watchHistoryClearConfirmTitle,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Text(
          l10n.watchHistoryClearConfirmMessage,
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.onSurfaceVariant,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Row(
          spacing: 16,
          children: [
            Expanded(
              child: DivineButton(
                label: l10n.commonCancel,
                type: DivineButtonType.secondary,
                expanded: true,
                onPressed: () => navigator.pop(false),
              ),
            ),
            Expanded(
              child: DivineButton(
                label: l10n.watchHistoryClearConfirmButton,
                type: DivineButtonType.error,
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
