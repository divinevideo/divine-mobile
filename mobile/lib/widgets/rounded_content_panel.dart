// ABOUTME: The content panel a nav-colored page frame holds below its app bar:
// ABOUTME: a darker surface whose top corners are rounded.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/widgets/rounded_grid_viewport.dart';

/// Holds a page's content on a panel with rounded top corners.
///
/// Pair it with a `Scaffold` whose `backgroundColor` is
/// `context.vineColors.nav`: the app bar and the page behind the corners
/// share that color, and the panel draws the seam Explore and the inbox draw.
///
/// Rows on the panel take the design system's list item layout: Divine list
/// rows switch to [DivineListLayout.spacious], and a plain `ListTile` gets the
/// same padding and gaps with its leading widget level with the title.
class RoundedContentPanel extends StatelessWidget {
  const RoundedContentPanel({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RoundedGridViewport(
      // A Material rather than a ColoredBox: list tiles paint their ink on the
      // nearest Material, which a colored box in between would hide.
      child: Material(
        color: context.vineColors.surfaceContainerHigh,
        child: DivineListStyle(
          layout: DivineListLayout.spacious,
          child: ListTileTheme.merge(
            contentPadding: DivineListItem.padding.copyWith(top: 0, bottom: 0),
            minVerticalPadding: DivineListItem.padding.top,
            horizontalTitleGap: DivineListItem.gap,
            titleAlignment: ListTileTitleAlignment.top,
            child: SizedBox.expand(child: child),
          ),
        ),
      ),
    );
  }
}
