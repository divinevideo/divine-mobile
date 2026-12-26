// ABOUTME: Tells the creator their new series could not be created, from the
// ABOUTME: Post button, and offers to try the post again.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';

/// Shows that the new series a post asked for was not created, so nothing was
/// posted, with a retry that runs [onRetry]. Letting it go cancels the post.
void showVideoSeriesNotCreatedSnackBar(
  BuildContext context, {
  required VoidCallback onRetry,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(
    DivineSnackbarContainer.snackBar(
      context.l10n.videoSeriesNotCreated,
      error: true,
      actionLabel: context.l10n.commonRetry,
      onActionPressed: () {
        messenger.hideCurrentSnackBar();
        onRetry();
      },
      duration: const Duration(seconds: 8),
    ),
  );
}
