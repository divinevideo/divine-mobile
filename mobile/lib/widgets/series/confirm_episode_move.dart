// ABOUTME: Asks the creator before moving published videos between series.
// ABOUTME: Shared by the series episode picker and a video's owner menu.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/l10n/l10n.dart';

/// Whether the creator chose to take [count] videos out of their old series.
Future<bool> confirmEpisodeMove(BuildContext context, int count) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final confirmed = await VineBottomSheetPrompt.show<bool>(
    context: context,
    sticker: .alert,
    title: context.l10n.seriesMoveEpisodesTitle,
    subtitle: context.l10n.seriesMoveEpisodesBody(count),
    primaryButtonText: context.l10n.seriesMoveEpisodesAction,
    onPrimaryPressed: () => navigator.pop(true),
    secondaryButtonText: context.l10n.commonCancel,
    onSecondaryPressed: () => navigator.pop(false),
  );
  return confirmed == true;
}
