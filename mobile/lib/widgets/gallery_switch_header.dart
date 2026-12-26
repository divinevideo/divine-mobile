// ABOUTME: The switch and create button on top of a gallery, as Explore's
// ABOUTME: Lists and Series tabs show them, floating over the scrolled cards.

import 'package:material_ui/material_ui.dart';
import 'package:openvine/widgets/collapsing_toggle.dart';
import 'package:openvine/widgets/floating_header_sliver.dart';

/// Space between the header and the edges of the tab.
const double _margin = 16;

/// Half the space between the switch and the first cards: this much belongs
/// to the switch, so cards passing under it never touch it.
const double _gap = 8;

/// How far the create button's 48px tap area reaches past the 44px it shows,
/// on each side.
const double _createButtonOverhang = 2;

/// A switch at the start and a create button across from it.
class GallerySwitchBar extends StatelessWidget {
  /// Creates the bar.
  const GallerySwitchBar({
    required this.toggle,
    required this.createButton,
    super.key,
  });

  /// The switch, usually a [CollapsingToggle].
  final Widget toggle;

  /// The button that creates what the gallery shows.
  final Widget createButton;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: toggle,
          ),
        ),
        createButton,
      ],
    );
  }
}

/// [child] on top of a gallery's scroll view: it scrolls away with the cards
/// and comes back whole as soon as the viewer scrolls up, wherever they are.
class GallerySwitchSliver extends StatelessWidget {
  /// Creates the header sliver.
  const GallerySwitchSliver({
    required this.ground,
    required this.child,
    super.key,
  });

  /// Where the switch ends, from the top of the scroll view.
  static const double switchBottom = _margin + CollapsingToggle.height;

  /// The space under the switch that belongs to it.
  static const double gap = _gap;

  /// The color behind the header, the same as behind the cards.
  final Color ground;

  /// What the header shows, usually a [GallerySwitchBar].
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FloatingHeaderSliver(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : CollapsingToggle.transitionDuration,
      child: ColoredBox(
        color: ground,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            _margin,
            _margin,
            _margin - _createButtonOverhang,
            _gap,
          ),
          child: child,
        ),
      ),
    );
  }
}
