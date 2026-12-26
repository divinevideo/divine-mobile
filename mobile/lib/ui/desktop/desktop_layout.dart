// ABOUTME: Decides where the desktop layout applies and tells the tree below:
// ABOUTME: a side rail on every screen, and the loop on a stage beside a panel

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Sizes of the desktop layout, from the Stage design.
abstract final class DesktopLayoutMetrics {
  /// Width of the rail along the leading edge.
  static const double railWidth = 88;

  /// Width of the panel beside the stage.
  static const double panelWidth = 400;

  /// Height of the bar over the top of the stage.
  static const double stageTopBarHeight = 72;

  /// The narrowest window the desktop layout is drawn in. A narrower one, as
  /// a browser window can be, keeps the layouts the app has without it.
  static const double minWindowWidth = 1100;

  /// The smallest window a desktop build lets the user resize to while the
  /// desktop layout is on.
  static const Size minWindowSize = Size(minWindowWidth, 700);

  /// The window a desktop build opens with while the desktop layout is on.
  static const Size defaultWindowSize = Size(1440, 900);
}

/// Whether the app runs where the desktop layout is offered: macOS, Windows,
/// Linux and the web. Tablets and foldables keep the large-screen layouts.
bool get isDesktopLayoutPlatform =>
    kIsWeb ||
    switch (defaultTargetPlatform) {
      TargetPlatform.macOS ||
      TargetPlatform.windows ||
      TargetPlatform.linux => true,
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.fuchsia => false,
    };

/// Whether a window of [size] has room for the desktop layout.
bool desktopLayoutFits(Size size) =>
    size.width >= DesktopLayoutMetrics.minWindowWidth;

/// Tells the screens below whether the desktop layout is drawn.
///
/// Published by the desktop frame around the whole app, so a screen opened
/// over the tabs reads the same answer as the tabs do.
class DesktopLayoutScope extends InheritedWidget {
  const DesktopLayoutScope({
    required this.isActive,
    required super.child,
    super.key,
  });

  /// Whether the desktop layout is drawn: its flag is on, the platform is one
  /// it is offered on and the window has room for it.
  final bool isActive;

  /// Whether the desktop layout is drawn around [context]. False where no
  /// frame is above it, as in a widget test.
  static bool isActiveOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<DesktopLayoutScope>()
          ?.isActive ??
      false;

  @override
  bool updateShouldNotify(DesktopLayoutScope oldWidget) =>
      isActive != oldWidget.isActive;
}
