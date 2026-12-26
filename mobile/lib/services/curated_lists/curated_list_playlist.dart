// ABOUTME: Applies playlist ordering and removals through the curated-list
// ABOUTME: mutation boundary, with manual validation and play order modes.

part of '../curated_list_service.dart';

extension _CuratedListPlaylist on CuratedListService {
  Future<bool> _removeVideoFromList(
    String listId,
    String videoEventId, {
    bool queued = true,
  }) async {
    try {
      final listIndex = _listIndex(listId);
      if (listIndex == -1) {
        Log.warning(
          'List not found: $listId',
          name: 'CuratedListService',
          category: LogCategory.system,
        );
        return false;
      }

      final list = _lists[listIndex];
      final updatedVideoIds = list.videoEventIds
          .where((id) => id != videoEventId)
          .toList();

      final updatedList = list.copyWith(
        videoEventIds: updatedVideoIds,
        updatedAt: clock.now(),
      );

      if (!await _commitListMutation(updatedList, queueUnsent: queued)) {
        return false;
      }

      Log.debug(
        '➖ Removed video from list "${list.name}": $videoEventId',
        name: 'CuratedListService',
        category: LogCategory.system,
      );

      return true;
    } catch (e) {
      Log.error(
        'Failed to remove video from list: $e',
        name: 'CuratedListService',
        category: LogCategory.system,
      );
      return false;
    }
  }

  Future<bool> _reorderVideos(String listId, List<String> newOrder) async {
    try {
      final listIndex = _listIndex(listId);
      if (listIndex == -1) {
        Log.warning(
          'List not found: $listId',
          name: 'CuratedListService',
          category: LogCategory.system,
        );
        return false;
      }

      final list = _lists[listIndex];

      // Validate that all current videos are included in the new order
      final currentVideos = Set<String>.from(list.videoEventIds);
      final newOrderSet = Set<String>.from(newOrder);

      if (currentVideos.difference(newOrderSet).isNotEmpty ||
          newOrderSet.difference(currentVideos).isNotEmpty) {
        Log.warning(
          'Invalid reorder: video lists do not match',
          name: 'CuratedListService',
          category: LogCategory.system,
        );
        return false;
      }

      final updatedList = list.copyWith(
        videoEventIds: newOrder,
        playOrder: PlayOrder.manual, // Set to manual when reordering
        updatedAt: clock.now(),
      );

      if (!await _commitListMutation(updatedList)) return false;

      Log.debug(
        '📱 Reordered videos in list "${list.name}"',
        name: 'CuratedListService',
        category: LogCategory.system,
      );

      return true;
    } catch (e) {
      Log.error(
        'Failed to reorder videos: $e',
        name: 'CuratedListService',
        category: LogCategory.system,
      );
      return false;
    }
  }

  List<String> _getOrderedVideoIds(String listId) {
    final list = getListById(listId);
    if (list == null) return [];
    // Series always play in creator order regardless of playOrder, while
    // keeping raw list positions intact for shared/chip index lookups.
    if (list.isSeries) return list.videoEventIds;

    switch (list.playOrder) {
      case PlayOrder.chronological:
        return list.videoEventIds; // Already in chronological order
      case PlayOrder.reverse:
        return list.videoEventIds.reversed.toList();
      case PlayOrder.manual:
        return list.videoEventIds; // Manual order as stored
      case PlayOrder.shuffle:
        final shuffled = List<String>.from(list.videoEventIds);
        shuffled.shuffle();
        return shuffled;
    }
  }
}
