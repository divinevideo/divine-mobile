// ABOUTME: Confirmation sheet shown before a list's visibility changes.
// ABOUTME: Warns what becoming public or private does to the list's videos.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/extensions/modal_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/pause_aware_modals.dart';

/// Asks the owner to confirm flipping a list's visibility.
///
/// [wasPublic] is the visibility the list has now. Resolves to false when the
/// sheet is dismissed without an answer.
Future<bool> confirmListVisibilityChange(
  BuildContext context, {
  required bool wasPublic,
  bool removesCollaborators = false,
  bool dropsChosenCover = false,
}) async {
  final confirmed = await context.showVideoPausingVineBottomSheet<bool>(
    scrollable: false,
    showHeaderDivider: false,
    body: _ListVisibilityChangePrompt(
      wasPublic: wasPublic,
      removesCollaborators: removesCollaborators,
      dropsChosenCover: dropsChosenCover,
    ),
  );
  return confirmed ?? false;
}

class _ListVisibilityChangePrompt extends StatelessWidget {
  const _ListVisibilityChangePrompt({
    required this.wasPublic,
    required this.removesCollaborators,
    required this.dropsChosenCover,
  });

  final bool wasPublic;
  final bool removesCollaborators;
  final bool dropsChosenCover;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return VineBottomSheetPrompt(
      sticker: wasPublic
          ? DivineStickerName.padlock
          : DivineStickerName.earthGlobe,
      title: wasPublic ? l10n.listMakePrivateTitle : l10n.listMakePublicTitle,
      subtitle: !wasPublic
          ? l10n.listMakePublicWarning
          : dropsChosenCover
          ? l10n.seriesMakePrivateDropsCoverWarning
          : l10n.listMakePrivateWarning,
      additionalText: wasPublic && removesCollaborators
          ? l10n.listPrivateCollaboratorsWarning
          : null,
      primaryButtonText: l10n.listContinue,
      onPrimaryPressed: () => context.popModalIfMounted(true),
      secondaryButtonText: l10n.commonCancel,
      onSecondaryPressed: () => context.popModalIfMounted(false),
    );
  }
}
