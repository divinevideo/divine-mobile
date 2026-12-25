// ABOUTME: Orders the viewer's own lists for the profile's Lists tab.
// ABOUTME: Newest list first, so a just-created list lands in the first slot.

import 'package:collection/collection.dart';
import 'package:models/models.dart';

/// [lists], newest `createdAt` first.
///
/// Lists created at the same instant keep their source order, so equal
/// timestamps never reshuffle between builds. Series whose ids are in
/// [seriesOnShelf] are left out, because the profile's series shelf shows them
/// instead. Every other series stays, so one the shelf has not read, or could
/// not, is never missing from both.
List<CuratedList> newestVideoListsOffShelf(
  List<CuratedList> lists, {
  Set<String> seriesOnShelf = const {},
}) => _newestFirst(
  lists.where((list) => !list.isSeries || !seriesOnShelf.contains(list.id)),
  (list) => list.createdAt,
);

/// [lists], newest `createdAt` first, keeping source order for equal
/// timestamps.
List<UserList> newestPeopleLists(List<UserList> lists) =>
    _newestFirst(lists, (list) => list.createdAt);

List<T> _newestFirst<T>(Iterable<T> lists, DateTime Function(T) createdAt) {
  final sorted = lists.toList();
  mergeSort(sorted, compare: (a, b) => createdAt(b).compareTo(createdAt(a)));
  return sorted;
}
