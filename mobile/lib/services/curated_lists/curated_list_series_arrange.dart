// ABOUTME: Saves a creator's new episode order and removals as one revision of
// ABOUTME: the series, over whatever it holds by the time it is read again.

part of '../curated_list_service.dart';

/// The items of [series] once its episodes are arranged as [after].
///
/// [before] is the order the creator started from, so anything missing from
/// [after] is one they took out. An episode another device added since then
/// goes last, and one it took out stays out. [removedAliases] are other names
/// the list may hold a removed episode by. Items that are not episodes keep
/// their place.
@visibleForTesting
List<String> arrangedSeriesItems(
  CuratedList series, {
  required List<String> before,
  required List<String> after,
  Set<String> removedAliases = const {},
}) {
  final episodes = series.seriesEpisodes.toSet();
  final known = before.toSet();
  final arranged = {
    ...after.where(episodes.contains),
    ...episodes.where((episode) => !known.contains(episode)),
  }.iterator;
  return [
    for (final item in series.videoEventIds)
      if (episodes.contains(item)) ...[
        if (arranged.moveNext()) arranged.current,
      ] else if (!removedAliases.contains(item))
        item,
  ];
}

extension _CuratedListSeriesArrange on CuratedListService {
  Future<bool> _arrangeSeries(
    String seriesId, {
    required List<String> before,
    required List<String> after,
    required Set<String> removedAliases,
  }) async {
    final owner = _relayGateway.currentAuthenticatedPubkey();
    final series = getListById(seriesId);
    if (owner == null || series == null) return false;
    var savedLocally = false;
    final saved = await _serializeListOperation<bool>(
      series.authorScopedId,
      () async {
        final current = getListById(series.authorScopedId);
        if (!_isCurrent(owner) ||
            current == null ||
            !current.isSeries ||
            current.pubkey != owner) {
          return false;
        }
        final items = arrangedSeriesItems(
          current,
          before: before,
          after: after,
          removedAliases: removedAliases,
        );
        if (const ListEquality<String>().equals(items, current.videoEventIds)) {
          return true;
        }
        try {
          if (await _commitListMutation(
            current.copyWith(videoEventIds: items, updatedAt: clock.now()),
            confirmed: true,
          )) {
            return true;
          }
        } on Object catch (error, stackTrace) {
          Log.error(
            'Arranging series ${current.authorScopedId} failed',
            name: 'CuratedListService',
            category: LogCategory.system,
            error: error,
            stackTrace: stackTrace,
          );
          return false;
        }
        // No relay took it. What this device durably saved is sent by the
        // next sync, so it counts; a save that threw may be in memory alone.
        return savedLocally = const ListEquality<String>().equals(
          items,
          _cacheStore.acknowledgedList(current.authorScopedId)?.videoEventIds,
        );
      },
      allowOfflineDraft: true,
      cancelled: false,
    );
    if (savedLocally) await _forgetSeriesLookup('30005:$owner:${series.id}');
    return saved;
  }
}
