// ABOUTME: Which bottom-nav branch and which Explore tab are selected
// ABOUTME: Shared state that outlives the widgets showing those tabs

import 'package:flutter_riverpod/legacy.dart';
import 'package:openvine/blocs/explore_tabs/explore_tabs_cubit.dart';

/// Provider to persist the current Explore tab by stable name across widget
/// recreation and feed-mode chrome updates.
///
/// Tab indices shift whenever optional tabs appear or disappear, so all shared
/// state outside the live TabController stores tab identity by name.
final exploreTabNameProvider = StateProvider<String>(
  (ref) => exploreDefaultTabName,
);

/// Index of the currently-active bottom-nav branch
/// (0 = Home, 1 = Explore, 2 = Inbox, 3 = Profile).
///
/// Kept in sync by [AppShell] from the StatefulShellRoute's
/// `navigationShell.currentIndex` — the authoritative active-tab signal set by
/// go_router. Backgrounded tab screens (e.g. the home feed) pause off this
/// rather than the URL-derived pageContext, which can lag on web for
/// StatefulShellRoute branch switches.
final activeBranchIndexProvider = StateProvider<int>((ref) => 0);
