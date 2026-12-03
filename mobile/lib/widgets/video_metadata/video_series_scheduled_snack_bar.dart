// ABOUTME: Tells the creator, from the Post button, that a series episode
// ABOUTME: cannot have a post time, so they clear one of the two.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';

/// Shows that a post cannot go out as a series episode with a post time
/// (#8105). Nothing was posted; the creator clears the post time or the
/// series and posts again.
void showVideoSeriesScheduledSnackBar(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    DivineSnackbarContainer.snackBar(
      context.l10n.videoSeriesScheduled,
      error: true,
      duration: const Duration(seconds: 8),
    ),
  );
}
