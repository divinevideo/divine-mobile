// ABOUTME: StateProvider persisting which kind of list the own-profile Lists
// ABOUTME: tab shows, so opening a list and coming back keeps the choice.

import 'package:flutter_riverpod/legacy.dart';
import 'package:openvine/features/lists_discovery/cubit/lists_gallery_kind_cubit.dart';

/// The kind of list chosen on the Lists tab, per signed-in viewer.
///
/// Outside the widget for the same reason as `profileTabIndexProvider`: the
/// profile's tabs unmount on a tab change and whenever the URL leaves the
/// profile route.
final profileListsKindProvider = StateProvider<Map<String?, ListsGalleryKind>>(
  (ref) => const {},
);
