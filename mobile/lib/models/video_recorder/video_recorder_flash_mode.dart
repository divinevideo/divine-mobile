// ABOUTME: Flash mode enum for camera recording
// ABOUTME: Defines flash modes (auto, torch, off) with corresponding icon assets

import 'package:divine_ui/divine_ui.dart';

/// Camera flash mode options.
enum DivineFlashMode {
  /// Auto flash mode.
  auto,

  /// Torch (always on) mode.
  torch,

  /// Flash off mode.
  off;

  /// Glyph representing the flash mode.
  ///
  /// Off shares the bolt with torch: the control strikes it through, so
  /// turning the flash on and off animates the slash rather than swapping
  /// glyphs.
  DivineIconName get icon => switch (this) {
    .off || .torch => .lightning,
    .auto => .lightningA,
  };
}
