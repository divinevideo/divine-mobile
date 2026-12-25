// ABOUTME: The desktop layout's tooltip: what a control does and the key that
// ABOUTME: does the same, shown beside it while the pointer rests on it

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/ui/desktop/desktop_key_cap.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';

/// Where a [DesktopTooltip] stands against its control.
enum DesktopTooltipSide {
  /// Past the control's trailing edge, centered on it.
  end,

  /// Before the control's leading edge, centered on it.
  start,

  /// Under the control, centered on it.
  below,
}

/// Shows [label], and the key of [shortcut] beside it, while a mouse rests
/// on [child].
///
/// Only in the desktop layout; elsewhere this is [child] alone. Screen
/// readers get nothing from it, since [child] names itself.
class DesktopTooltip extends StatelessWidget {
  const DesktopTooltip({
    required this.label,
    required this.child,
    this.shortcut,
    this.side = DesktopTooltipSide.end,
    super.key,
  });

  /// The gap between the control and the tooltip.
  static const double gap = 12;

  /// How long the pointer rests on the control before the tooltip shows.
  static const Duration waitDuration = Duration(milliseconds: 400);

  final String label;
  final SingleActivator? shortcut;
  final DesktopTooltipSide side;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!DesktopLayoutScope.isActiveOf(context)) return child;
    final colors = context.vineColors;
    final shortcut = this.shortcut;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Tooltip(
      richMessage: WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Text(
              label,
              style: VineTheme.labelLargeFont(color: colors.inverseOnSurface),
            ),
            if (shortcut != null) DesktopKeyCap(shortcut: shortcut),
          ],
        ),
      ),
      waitDuration: waitDuration,
      // Hover alone opens it: a long press on these controls has uses of its
      // own, such as listing who liked the video.
      triggerMode: TooltipTriggerMode.manual,
      ignorePointer: true,
      excludeFromSemantics: true,
      constraints: const BoxConstraints(),
      padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 8, 6),
      margin: EdgeInsets.zero,
      decoration: BoxDecoration(
        color: colors.inverseSurface,
        borderRadius: BorderRadius.circular(8),
      ),
      positionDelegate: (position) => tooltipOffset(
        position,
        side: side,
        isRtl: isRtl,
      ),
      child: child,
    );
  }

  /// Where the tooltip's top left corner goes: at [side] of its control,
  /// [gap] away, and always inside the overlay.
  @visibleForTesting
  static Offset tooltipOffset(
    TooltipPositionContext position, {
    required DesktopTooltipSide side,
    required bool isRtl,
  }) {
    final target = position.target;
    final reach = position.targetSize / 2;
    final size = position.tooltipSize;
    final centeredTop = target.dy - size.height / 2;
    final pastRight = Offset(target.dx + reach.width + gap, centeredTop);
    final pastLeft = Offset(
      target.dx - reach.width - gap - size.width,
      centeredTop,
    );
    final offset = switch (side) {
      DesktopTooltipSide.end => isRtl ? pastLeft : pastRight,
      DesktopTooltipSide.start => isRtl ? pastRight : pastLeft,
      DesktopTooltipSide.below => Offset(
        target.dx - size.width / 2,
        target.dy + reach.height + gap,
      ),
    };
    final limit = position.overlaySize;
    double within(double value, double extent, double available) =>
        available.isFinite && available > extent
        ? value.clamp(0, available - extent)
        : value;
    return Offset(
      within(offset.dx, size.width, limit.width),
      within(offset.dy, size.height, limit.height),
    );
  }
}
