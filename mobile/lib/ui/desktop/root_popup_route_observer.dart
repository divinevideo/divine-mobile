// ABOUTME: Counts the dialogs, sheets and menus open on the root navigator,
// ABOUTME: so the desktop rail, which sits outside it, can go behind them

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The app's [RootPopupRouteObserver], registered on the root navigator.
final rootPopupRouteObserverProvider = Provider<RootPopupRouteObserver>((ref) {
  final observer = RootPopupRouteObserver();
  ref.onDispose(observer.dispose);
  return observer;
});

/// Counts the popup routes (dialogs, bottom sheets, menus) on its navigator.
///
/// The desktop rail is drawn beside the root navigator, not inside it, so a
/// popup's barrier does not reach it. While [openPopups] is above zero the
/// rail covers itself and takes no clicks, as it would under the barrier.
class RootPopupRouteObserver extends NavigatorObserver {
  final ValueNotifier<int> _openPopups = ValueNotifier<int>(0);

  /// How many popup routes are open.
  ValueListenable<int> get openPopups => _openPopups;

  int _count = 0;
  bool _publishScheduled = false;
  bool _disposed = false;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _add(route, 1);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _add(route, -1);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _add(route, -1);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _add(oldRoute, -1);
    _add(newRoute, 1);
  }

  void _add(Route<dynamic>? route, int delta) {
    if (route is! PopupRoute) return;
    _count = (_count + delta).clamp(0, 1 << 30);
    _publish();
  }

  /// Publishes the count, after the frame when the navigator reports a route
  /// while it builds: a listener rebuilding then would be marked dirty during
  /// the build.
  void _publish() {
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase != SchedulerPhase.persistentCallbacks) {
      _openPopups.value = _count;
      return;
    }
    if (_publishScheduled) return;
    _publishScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _publishScheduled = false;
      if (!_disposed) _openPopups.value = _count;
    });
  }

  /// Releases the count's listeners.
  void dispose() {
    _disposed = true;
    _openPopups.dispose();
  }
}
