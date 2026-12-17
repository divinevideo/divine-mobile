// ABOUTME: StateProvider persisting which kind of list the own-profile Lists
// ABOUTME: tab shows, so opening a list and coming back keeps the choice.

import 'package:flutter_riverpod/legacy.dart';
import 'package:openvine/models/lists_gallery_kind.dart';

/// The kind of list the Lists tab opens on until the viewer chooses one.
const ListsGalleryKind profileListsDefaultKind = ListsGalleryKind.people;

/// The kind of list chosen on the Lists tab, keyed by the signed-in viewer's
/// hex pubkey.
///
/// Outside the widget for the same reason as `profileTabIndexProvider`: the
/// profile's tabs unmount on a tab change and whenever the URL leaves the
/// profile route.
final profileListsKindProvider = StateProvider<Map<String?, ListsGalleryKind>>(
  (ref) => const {},
);
