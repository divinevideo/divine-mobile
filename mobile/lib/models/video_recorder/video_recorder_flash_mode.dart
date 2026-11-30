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
  /// Off shares the bolt with torch and the control strikes it through, so
  /// stepping from off to torch only lifts the slash; stepping from auto to
  /// off swaps the glyph as the slash draws in.
  DivineIconName get icon => switch (this) {
    .off || .torch => .lightning,
    .auto => .lightningA,
  };
}
