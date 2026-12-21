import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';

/// Paints the bottom-nav color behind rounded shell corners.
class NavRoundedShell extends StatelessWidget {
  const NavRoundedShell({
    required this.child,
    this.innerColor,
    super.key,
  });

  final Widget child;

  /// Surface painted inside the rounded corners. Defaults to the content
  /// surface of the active appearance mode.
  final Color? innerColor;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.vineColors.nav,
    child: ClipRRect(
      // The desktop layout has no bottom nav for the corners to round
      // towards: its rail stands beside the screens.
      borderRadius: DesktopLayoutScope.isActiveOf(context)
          ? BorderRadius.zero
          : const BorderRadius.vertical(
              bottom: Radius.circular(VineTheme.shellCornerRadius),
            ),
      child: ColoredBox(
        color: innerColor ?? context.vineColors.surface,
        child: child,
      ),
    ),
  );
}
