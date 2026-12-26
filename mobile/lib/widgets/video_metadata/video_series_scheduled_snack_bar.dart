// ABOUTME: Tells the creator, from the Post button, that a 60s recording
// ABOUTME: cannot have a post time, so they clear it.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';

/// Shows that a 60s recording cannot go out as its series at a post time
/// (#8105). Nothing was posted; the creator clears the post time and posts
/// again.
void showVideoSeriesScheduledSnackBar(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    DivineSnackbarContainer.snackBar(
      context.l10n.videoSeriesScheduled,
      error: true,
      duration: const Duration(seconds: 8),
    ),
  );
}
