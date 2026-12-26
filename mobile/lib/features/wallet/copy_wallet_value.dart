// ABOUTME: Copies wallet values and reports whether the clipboard took them.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/clipboard_utils.dart';

/// Confirms a wallet copy or reports a localized failure.
Future<void> copyWalletValue(
  BuildContext context,
  String value, {
  required String successMessage,
}) async {
  final copied = await ClipboardUtils.copyVerified(
    context,
    value,
    message: successMessage,
  );
  if (copied || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    DivineSnackbarContainer.snackBar(
      context.l10n.walletGenericError,
      error: true,
    ),
  );
}
