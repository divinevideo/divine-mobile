// ABOUTME: Tells the crash reporter which screen is open, so a report without
// ABOUTME: an app frame in its stack still says where in the app it happened.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:openvine/observability/crash_reporter.dart';

/// Leaves a crash-report breadcrumb for every screen the router shows and for
/// every dialog, sheet and page opened on the root navigator, and keeps the
/// [screenKey] and [overlaysKey] keys current.
///
/// What opens on a tab's own navigator is not seen.
///
/// A screen is named by its route pattern, such as `/profile/:npub`, and never
/// by its location, which names accounts and videos.
class CrashNavigationRecorder extends NavigatorObserver {
  /// Creates a [CrashNavigationRecorder] writing to [_reporter].
  ///
  /// Switching accounts replaces the router, and the old one never reports
  /// what it had open as closed, so a new recorder starts the key over.
  CrashNavigationRecorder(this._reporter) {
    _publishOverlays();
  }

  /// Crash-report key holding the pattern of the open route.
  static const screenKey = 'screen';

  /// Crash-report key holding what is open above that route, topmost last.
  static const overlaysKey = 'screen_overlays';

  static const _none = 'none';

  /// Route names in the app are fixed words. One holding anything else could
  /// name an account, so the kind of route is given instead.
  static final _fixedName = RegExp(r'^[A-Za-z][A-Za-z_/-]{0,60}$');

  final CrashReporter _reporter;
  final _overlays = <Route<dynamic>>[];

  /// The match last recorded. Its location stays in here: it only tells one
  /// profile from the next, which share a pattern.
  (String screen, LocalKey? page, String? location)? _recorded;

  /// Records the screen [matches] shows.
  void recordMatches(RouteMatchList matches) {
    final screen = _patternOf(matches);
    if (screen == null) return;
    final last = matches.isError ? null : matches.last;
    final shown = (screen, last?.pageKey, last?.matchedLocation);
    if (shown == _recorded) return;
    _recorded = shown;
    _reporter.log('Screen: $screen');
    unawaited(_reporter.setCustomKey(screenKey, screen));
  }

  static String? _patternOf(RouteMatchList matches) {
    if (matches.isError) return 'error';
    if (matches.isEmpty) return null;
    final last = matches.last;
    return last is ImperativeRouteMatch
        ? _patternOf(last.matches)
        : matches.fullPath;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _opened(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _closed(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _closed(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute != null) _closed(oldRoute);
    if (newRoute != null) _opened(newRoute);
  }

  void _opened(Route<dynamic> route) {
    // The router's own pages, which recordMatches covers.
    if (route.settings is Page) return;
    _overlays.add(route);
    _reporter.log('Opened ${_nameOf(route)}');
    _publishOverlays();
  }

  void _closed(Route<dynamic> route) {
    if (!_overlays.remove(route)) return;
    _reporter.log('Closed ${_nameOf(route)}');
    _publishOverlays();
  }

  void _publishOverlays() => unawaited(
    _reporter.setCustomKey(
      overlaysKey,
      _overlays.isEmpty ? _none : _overlays.map(_nameOf).join(' > '),
    ),
  );

  static String _nameOf(Route<dynamic> route) {
    final name = route.settings.name;
    return name != null && _fixedName.hasMatch(name)
        ? name
        : '${route.runtimeType}';
  }
}
