// ABOUTME: The small draft badge on a draft's picture: in the composer's field,
// ABOUTME: on the bubble while it sends, and on its cover once it is sent.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';

/// Marks a picture as a draft, which goes out as an editable project.
///
/// Sits [inset] from the picture's bottom start corner. It says nothing to
/// screen readers: the picture's own label already calls it a draft.
class DmDraftBadge extends StatelessWidget {
  const DmDraftBadge({super.key});

  /// How far the badge sits from the picture's bottom and start edges.
  static const double inset = 6;

  @override
  Widget build(BuildContext context) {
    // Drawn over a picture, so fixed media chrome rather than palette.
    return const ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: VineTheme.scrim56,
          borderRadius: BorderRadius.all(Radius.circular(6)),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: DivineIcon(
            icon: DivineIconName.videoDraft,
            color: VineTheme.whiteText,
            size: 16,
          ),
        ),
      ),
    );
  }
}
