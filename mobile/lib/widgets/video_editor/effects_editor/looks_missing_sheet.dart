// ABOUTME: Asks what to do when a video cannot be generated because a color
// ABOUTME: look on it did not download: try again, or go on without it.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/looks_missing_choice.dart';

/// Says that a look on the video did not download and asks what to do.
///
/// Resolves to `null` when the sheet was dismissed, such as to go back to the
/// editor and pick another look.
Future<LooksMissingChoice?> showLooksMissingSheet(BuildContext context) {
  final l10n = context.l10n;
  // The sheet opens above the tab shell, so that is where it is closed.
  final navigator = Navigator.of(context, rootNavigator: true);
  return VineBottomSheetPrompt.show<LooksMissingChoice>(
    context: context,
    sticker: .alert,
    title: l10n.videoMetadataLooksMissingTitle,
    subtitle: l10n.videoMetadataLooksMissingBody,
    primaryButtonText: l10n.commonRetry,
    onPrimaryPressed: () => navigator.pop(LooksMissingChoice.retry),
    secondaryButtonText: l10n.videoMetadataLooksMissingLeaveOut,
    onSecondaryPressed: () => navigator.pop(LooksMissingChoice.leaveOut),
  );
}
