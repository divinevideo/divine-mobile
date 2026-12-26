// ABOUTME: The colour behind the content of every profile tab.
// ABOUTME: Shared so the Lists tab's gallery matches the grids beside it.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';

/// The colour behind the profile's tabs, in either appearance.
Color profileTabGround(VineThemeColors colors) =>
    colors.isLight ? colors.surface : colors.surfaceContainerHigh;
