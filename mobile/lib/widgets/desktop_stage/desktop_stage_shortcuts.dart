// ABOUTME: The keys that act on the video on the desktop stage, shared by its
// ABOUTME: shortcuts, its right-click menu and the tooltips that show them

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/ui/desktop/desktop_key_cap.dart';
import 'package:openvine/ui/feed_keyboard_shortcuts.dart';

/// The keys of the stage's actions, beside the feed's own
/// ([FeedShortcutKeys]). They do not repeat while held.
abstract final class DesktopStageShortcuts {
  static const like = SingleActivator(
    LogicalKeyboardKey.keyL,
    includeRepeats: false,
  );
  static const comment = SingleActivator(
    LogicalKeyboardKey.keyC,
    includeRepeats: false,
  );
  static const revine = SingleActivator(
    LogicalKeyboardKey.keyR,
    shift: true,
    includeRepeats: false,
  );
  static const share = SingleActivator(
    LogicalKeyboardKey.keyS,
    includeRepeats: false,
  );
  static const save = SingleActivator(
    LogicalKeyboardKey.keyB,
    includeRepeats: false,
  );
  static const toggleReactions = SingleActivator(
    LogicalKeyboardKey.keyR,
    includeRepeats: false,
  );
  static const previousVideo = SingleActivator(
    LogicalKeyboardKey.keyK,
    includeRepeats: false,
  );
  static const nextVideo = SingleActivator(
    LogicalKeyboardKey.keyJ,
    includeRepeats: false,
  );

  /// ⌘C on a Mac, Ctrl+C elsewhere.
  static SingleActivator get copyLink =>
      commandShortcut(LogicalKeyboardKey.keyC);
}
