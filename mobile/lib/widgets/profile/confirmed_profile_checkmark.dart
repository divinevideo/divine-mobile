// ABOUTME: Clickable Confirmed checkmark for profiles with Divine Confirmation
// ABOUTME: and at least one verified external link. Visually separate from the
// ABOUTME: Supporter halo, NIP-05 handle resolution, and the team checkmark.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';

/// Scalloped green seal checkmark indicating an actively Confirmed profile.
///
/// Built independently of `SpecialProfileCheckmark` (the retiring blue team
/// badge) and distinct from both the Supporter avatar halo and unmarked NIP-05
/// handles.
class ConfirmedProfileCheckmark extends StatelessWidget {
  /// Creates a [ConfirmedProfileCheckmark].
  const ConfirmedProfileCheckmark({
    super.key,
    this.size = 16,
  });

  /// Diameter of the seal checkmark glyph.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.profileConfirmedBadgeTitle,
      container: true,
      child: ExcludeSemantics(
        child: DivineIcon(
          icon: DivineIconName.sealCheckFill,
          color: context.vineColors.accentPositive,
          size: size,
        ),
      ),
    );
  }
}
