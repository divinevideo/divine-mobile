// ABOUTME: Sizes the macOS and Linux window for the desktop layout: a larger
// ABOUTME: minimum while it is on, the phone-shaped one the app has without it

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/startup/window_size_constants.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:window_manager/window_manager.dart';

/// Whether startup sizes this platform's window through `window_manager`.
bool get managesDesktopWindow =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux);

final Completer<void> _initialWindowSetup = Completer<void>();

/// Reports that startup has finished setting the window up, or has given up:
/// later changes to its size wait for this, so startup's own size and minimum
/// cannot land on top of them.
void markInitialWindowSetupDone() {
  if (!_initialWindowSetup.isCompleted) _initialWindowSetup.complete();
}

/// Sizes the window for the desktop layout while it is [enabled].
///
/// On, the window cannot be made too small for the layout, and one that is
/// grows to the layout's default size. Off, the window gets back the minimum
/// it has without the layout and keeps its size.
///
/// Does nothing where startup does not manage the window: the web, Windows
/// and phones. There a window too narrow for the layout keeps the layouts
/// the app has without it.
Future<void> applyDesktopLayoutWindowSize({required bool enabled}) async {
  if (!managesDesktopWindow) return;
  await _initialWindowSetup.future;
  try {
    if (!enabled) {
      await windowManager.setMinimumSize(
        const Size(
          WindowSizeConstants.baseWidth,
          WindowSizeConstants.baseHeight,
        ),
      );
      return;
    }
    const minimum = DesktopLayoutMetrics.minWindowSize;
    await windowManager.setMinimumSize(minimum);
    final size = await windowManager.getSize();
    if (size.width < minimum.width || size.height < minimum.height) {
      await windowManager.setSize(DesktopLayoutMetrics.defaultWindowSize);
      await windowManager.center();
    }
  } on Object catch (error, stackTrace) {
    // The window keeps the size it has; the layout falls back to the ones
    // the app has without it while the window is too narrow.
    Log.error(
      'Could not size the window for the desktop layout',
      name: 'DesktopWindow',
      category: LogCategory.ui,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
