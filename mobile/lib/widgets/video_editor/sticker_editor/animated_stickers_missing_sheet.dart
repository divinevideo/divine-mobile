// ABOUTME: Asks what to do when a video cannot be generated because animated
// ABOUTME: stickers did not download: try again, or use their still version.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:models/models.dart' show StickerData;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/services/video_editor/video_render_failures.dart';

export 'package:openvine/services/video_editor/video_render_failures.dart'
    show AnimatedStickersMissingChoice;

/// The names of [stickers] in the creator's language, as one list.
String stickerNames(BuildContext context, Iterable<StickerData> stickers) {
  final languageCode = Localizations.localeOf(context).languageCode;
  return {
    for (final sticker in stickers) sticker.description.resolve(languageCode),
  }.join(', ');
}

/// Names the [stickers] that did not download and asks what to do about them.
///
/// Resolves to `null` when the sheet was dismissed, such as to go back to the
/// editor and take a sticker out.
Future<AnimatedStickersMissingChoice?> showAnimatedStickersMissingSheet(
  BuildContext context,
  List<StickerData> stickers,
) {
  final l10n = context.l10n;
  // The sheet opens above the tab shell, so that is where it is closed.
  final navigator = Navigator.of(context, rootNavigator: true);
  return VineBottomSheetPrompt.show<AnimatedStickersMissingChoice>(
    context: context,
    sticker: .alert,
    title: l10n.videoMetadataAnimatedStickersMissingTitle,
    subtitle: l10n.videoMetadataAnimatedStickersMissingBody(
      stickerNames(context, stickers),
    ),
    primaryButtonText: l10n.commonRetry,
    onPrimaryPressed: () => navigator.pop(AnimatedStickersMissingChoice.retry),
    secondaryButtonText: l10n.videoMetadataAnimatedStickersMissingUseStill,
    onSecondaryPressed: () =>
        navigator.pop(AnimatedStickersMissingChoice.useStill),
  );
}
