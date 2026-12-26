// ABOUTME: Draws a keyboard shortcut as a key cap, the way the desktop menus,
// ABOUTME: tooltips and dialogs show which keys do the same thing

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The modifier that stands for "command" on this platform: ⌘ on Apple's,
/// Ctrl elsewhere. The web reports the platform its browser runs on.
bool get usesAppleShortcuts => switch (defaultTargetPlatform) {
  TargetPlatform.macOS || TargetPlatform.iOS => true,
  TargetPlatform.android ||
  TargetPlatform.fuchsia ||
  TargetPlatform.linux ||
  TargetPlatform.windows => false,
};

/// The shortcut for [key] with the platform's command modifier.
SingleActivator commandShortcut(LogicalKeyboardKey key) => SingleActivator(
  key,
  meta: usesAppleShortcuts,
  control: !usesAppleShortcuts,
  includeRepeats: false,
);

/// [shortcut] as this platform writes it: "⇧R" on a Mac, "Shift+R" on
/// Windows and Linux.
String shortcutLabel(BuildContext context, SingleActivator shortcut) {
  final l10n = MaterialLocalizations.of(context);
  final key = switch (shortcut.trigger) {
    LogicalKeyboardKey.arrowUp => '↑',
    LogicalKeyboardKey.arrowDown => '↓',
    LogicalKeyboardKey.space => l10n.keyboardKeySpace,
    LogicalKeyboardKey.escape => l10n.keyboardKeyEscape,
    final trigger => trigger.keyLabel.toUpperCase(),
  };
  if (usesAppleShortcuts) {
    return [
      if (shortcut.control) '⌃',
      if (shortcut.alt) '⌥',
      if (shortcut.shift) '⇧',
      if (shortcut.meta) '⌘',
      key,
    ].join();
  }
  return [
    if (shortcut.control) l10n.keyboardKeyControl,
    if (shortcut.alt) l10n.keyboardKeyAlt,
    if (shortcut.shift) l10n.keyboardKeyShift,
    if (shortcut.meta) l10n.keyboardKeyMeta,
    key,
  ].join('+');
}

/// A key cap with [shortcut] on it.
///
/// Hidden from screen readers: the control it stands beside names what it
/// does, and a reader has keys of its own.
class DesktopKeyCap extends StatelessWidget {
  const DesktopKeyCap({required this.shortcut, super.key});

  final SingleActivator shortcut;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.containerLow,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: colors.outline),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 22),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Text(
              shortcutLabel(context, shortcut),
              textAlign: TextAlign.center,
              maxLines: 1,
              style: VineTheme.labelSmallFont(color: colors.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }
}
