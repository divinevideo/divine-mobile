// ABOUTME: The desktop layout's menu: opens at the pointer or under a control,
// ABOUTME: and is worked with the mouse or with the arrow, Return and Esc keys

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart' show SemanticsRole;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/ui/desktop/desktop_key_cap.dart';

/// One line of a [DesktopMenuAnchor]'s menu.
sealed class DesktopMenuEntry {
  const DesktopMenuEntry();
}

/// A line between groups of items.
class DesktopMenuDivider extends DesktopMenuEntry {
  const DesktopMenuDivider();
}

/// Something to choose in the menu.
class DesktopMenuItem extends DesktopMenuEntry {
  const DesktopMenuItem({
    required this.label,
    required this.onSelected,
    this.icon,
    this.shortcut,
    this.isDestructive = false,
    this.isSelected = false,
    this.semanticIdentifier,
  });

  final String label;

  /// Called once the menu has closed.
  final VoidCallback onSelected;

  final DivineIconName? icon;

  /// The key that does the same without the menu.
  final SingleActivator? shortcut;

  /// Drawn in the error color, as for reporting or deleting.
  final bool isDestructive;

  /// Whether this is the choice in effect, which gets a check mark.
  final bool isSelected;

  final String? semanticIdentifier;
}

/// Anchors a menu to [child].
///
/// [controller] opens it: at a point within [child] when given a position, as
/// a right click does, and under [child] otherwise, as a button does. It is
/// not a route, so a video behind it keeps playing. A click anywhere else, or
/// Esc, closes it and does nothing more.
class DesktopMenuAnchor extends StatefulWidget {
  const DesktopMenuAnchor({
    required this.controller,
    required this.entriesBuilder,
    required this.child,
    this.width = 272,
    this.onOpen,
    super.key,
  });

  /// How close the menu comes to the edges of the window.
  static const double windowMargin = 8;

  final MenuController controller;

  /// Builds what the menu holds, each time it is drawn.
  final List<DesktopMenuEntry> Function(BuildContext context) entriesBuilder;

  final double width;

  final VoidCallback? onOpen;

  final Widget child;

  @override
  State<DesktopMenuAnchor> createState() => _DesktopMenuAnchorState();
}

class _DesktopMenuAnchorState extends State<DesktopMenuAnchor> {
  final _menuFocus = FocusScopeNode(debugLabel: 'DesktopMenu');

  /// What held keyboard focus before the menu opened, which gets it back.
  FocusNode? _focusBefore;

  @override
  void dispose() {
    _menuFocus.dispose();
    super.dispose();
  }

  void _handleOpen() {
    final focused = FocusManager.instance.primaryFocus;
    if (focused != null && !focused.ancestors.contains(_menuFocus)) {
      _focusBefore = focused;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.controller.isOpen) _menuFocus.requestFocus();
    });
    widget.onOpen?.call();
  }

  void _handleClose() {
    final before = _focusBefore;
    _focusBefore = null;
    if (_menuFocus.hasFocus && before?.context != null) before?.requestFocus();
  }

  void _select(DesktopMenuItem item) {
    widget.controller.close();
    item.onSelected();
  }

  @override
  Widget build(BuildContext context) {
    return RawMenuAnchor(
      controller: widget.controller,
      useRootOverlay: true,
      consumeOutsideTaps: true,
      onOpen: _handleOpen,
      onClose: _handleClose,
      overlayBuilder: (context, info) => CustomSingleChildLayout(
        delegate: _MenuLayout(
          anchor: info.anchorRect,
          position: info.position,
          textDirection: Directionality.of(context),
        ),
        child: TapRegion(
          groupId: info.tapRegionGroupId,
          consumeOutsideTaps: true,
          onTapOutside: (_) => widget.controller.close(),
          child: FocusScope(
            node: _menuFocus,
            child: Shortcuts(
              shortcuts: const {
                SingleActivator(LogicalKeyboardKey.arrowDown):
                    NextFocusIntent(),
                SingleActivator(LogicalKeyboardKey.arrowUp):
                    PreviousFocusIntent(),
                SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
              },
              child: Actions(
                actions: {
                  DismissIntent: DismissMenuAction(
                    controller: widget.controller,
                  ),
                },
                child: _MenuSurface(
                  width: widget.width,
                  entries: widget.entriesBuilder(context),
                  onSelected: _select,
                ),
              ),
            ),
          ),
        ),
      ),
      child: widget.child,
    );
  }
}

/// Puts the menu at the pointer, or 8 px under its anchor, and moves it as
/// far as it needs to stay in the window.
class _MenuLayout extends SingleChildLayoutDelegate {
  const _MenuLayout({
    required this.anchor,
    required this.position,
    required this.textDirection,
  });

  final Rect anchor;
  final Offset? position;
  final TextDirection textDirection;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(constraints.biggest).deflate(
        const EdgeInsets.all(DesktopMenuAnchor.windowMargin),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final position = this.position;
    final isRtl = textDirection == TextDirection.rtl;
    final start = position == null
        ? (isRtl ? anchor.bottomRight : anchor.bottomLeft) + const Offset(0, 8)
        : anchor.topLeft + position;
    const margin = DesktopMenuAnchor.windowMargin;
    return Offset(
      (isRtl ? start.dx - childSize.width : start.dx).clamp(
        margin,
        size.width - childSize.width - margin,
      ),
      start.dy.clamp(margin, size.height - childSize.height - margin),
    );
  }

  @override
  bool shouldRelayout(_MenuLayout oldDelegate) =>
      anchor != oldDelegate.anchor ||
      position != oldDelegate.position ||
      textDirection != oldDelegate.textDirection;
}

class _MenuSurface extends StatelessWidget {
  const _MenuSurface({
    required this.width,
    required this.entries,
    required this.onSelected,
  });

  final double width;
  final List<DesktopMenuEntry> entries;
  final ValueChanged<DesktopMenuItem> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Semantics(
      role: SemanticsRole.menu,
      container: true,
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.outlineMuted),
          boxShadow: const [
            BoxShadow(
              color: VineTheme.scrim50,
              offset: Offset(0, 12),
              blurRadius: 32,
            ),
          ],
        ),
        child: SizedBox(
          width: width,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 2,
              children: [
                for (final entry in entries)
                  switch (entry) {
                    DesktopMenuDivider() => const _MenuDivider(),
                    final DesktopMenuItem item => _MenuItem(
                      item: item,
                      onSelected: () => onSelected(item),
                    ),
                  },
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuDivider extends StatelessWidget {
  const _MenuDivider();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: ColoredBox(
      color: context.vineColors.outlineMuted,
      child: const SizedBox(height: 1),
    ),
  );
}

/// One item: lit while the pointer is on it or the arrow keys reached it.
///
/// Hovering moves keyboard focus too, so there is only ever one lit item and
/// the arrows go on from the one under the pointer.
class _MenuItem extends StatefulWidget {
  const _MenuItem({required this.item, required this.onSelected});

  final DesktopMenuItem item;
  final VoidCallback onSelected;

  @override
  State<_MenuItem> createState() => _MenuItemState();
}

class _MenuItemState extends State<_MenuItem> {
  final _focusNode = FocusNode(debugLabel: 'DesktopMenuItem');
  bool _focused = false;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final item = widget.item;
    final foreground = item.isDestructive
        ? colors.onErrorContainer
        : colors.onSurface;
    final icon = item.icon;
    final shortcut = item.shortcut;
    return Semantics(
      identifier: item.semanticIdentifier,
      role: SemanticsRole.menuItem,
      button: true,
      selected: item.isSelected ? true : null,
      label: item.label,
      onTap: widget.onSelected,
      excludeSemantics: true,
      child: FocusableActionDetector(
        focusNode: _focusNode,
        includeFocusSemantics: false,
        mouseCursor: SystemMouseCursors.click,
        onFocusChange: (value) => setState(() => _focused = value),
        onShowHoverHighlight: (hovered) {
          if (hovered) {
            _focusNode.requestFocus();
          } else {
            _focusNode.unfocus();
          }
        },
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onSelected();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onSelected,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _focused ? colors.onSurface.withValues(alpha: 0.08) : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 36),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  spacing: 10,
                  children: [
                    if (icon != null)
                      DivineIcon(icon: icon, size: 18, color: foreground),
                    Expanded(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: VineTheme.bodyMediumFont(color: foreground),
                      ),
                    ),
                    if (item.isSelected)
                      DivineIcon(
                        icon: DivineIconName.check,
                        size: 18,
                        color: colors.accentPositive,
                      ),
                    if (shortcut != null) DesktopKeyCap(shortcut: shortcut),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
