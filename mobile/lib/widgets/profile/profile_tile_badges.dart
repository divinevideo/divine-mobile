// ABOUTME: Glyphs over a profile grid tile, such as the pin and the lock.
// ABOUTME: Decorative; the tile's semantics carry the same information.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';

/// The glyphs in a tile's top-end corner, per the Figma profile design: 18dp,
/// white, 8dp in from the thumbnail's edges, no backing shape by default.
///
/// Decorative: the tile's semantic value already says what they mean. Static
/// white rather than a `vineColors` token because the ground is the thumbnail,
/// not an app surface, and they ignore the system text scale so they cannot
/// outgrow the fixed-size cell they overlay.
class ProfileTileBadges extends StatelessWidget {
  const ProfileTileBadges({
    required this.icons,
    this.hasScrim = false,
    super.key,
  });

  final List<DivineIconName> icons;

  /// Darkens the ground, for a glyph that must show on a bright thumbnail too.
  final bool hasScrim;

  static const double _inset = 8;
  static const double _size = 18;
  static const double _scrimPadding = 5;

  @override
  Widget build(BuildContext context) {
    // The scrim grows outward, so the glyphs stay where they are without it.
    final padding = hasScrim ? _scrimPadding : 0.0;
    return PositionedDirectional(
      top: _inset - padding,
      end: _inset - padding,
      child: ExcludeSemantics(
        child: MediaQuery.withNoTextScaling(
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: hasScrim ? VineTheme.scrim50 : null,
              shape: const StadiumBorder(),
            ),
            child: Padding(
              padding: EdgeInsets.all(padding),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  for (final icon in icons)
                    DivineIcon(
                      icon: icon,
                      size: _size,
                      color: VineTheme.whiteText,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
