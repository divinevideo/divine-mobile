// ABOUTME: Tells the creator their new series could not be created, from the
// ABOUTME: Post button, and offers to try the post again.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/l10n/l10n.dart';

/// Shows that the new series a post asked for is not ready, for [reason], so
/// nothing was posted, with a retry that runs [onRetry]. Letting it go cancels
/// the post.
void showVideoSeriesNotCreatedSnackBar(
  BuildContext context, {
  required VideoSeriesNotCreatedReason reason,
  required VoidCallback onRetry,
}) {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(
    DivineSnackbarContainer.snackBar(
      switch (reason) {
        .notCreated => l10n.videoSeriesNotCreated,
        .notSaved => l10n.videoMetadataFailedToSaveSnackbar,
        .storageFull => l10n.publishErrorLowStorage,
      },
      error: true,
      actionLabel: l10n.commonRetry,
      onActionPressed: () {
        messenger.hideCurrentSnackBar();
        onRetry();
      },
      duration: const Duration(seconds: 8),
    ),
  );
}
