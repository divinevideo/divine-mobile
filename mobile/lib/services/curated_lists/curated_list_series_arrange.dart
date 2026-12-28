// ABOUTME: Saves a creator's new episode order and removals as one revision of
// ABOUTME: the series, over whatever it holds by the time it is read again.

part of '../curated_list_service.dart';

/// Looks up other references to removed episodes in the latest revision.
typedef ResolveRemovedAliases = Future<Set<String>> Function(
  CuratedList series,
);

/// Replays the editor's changes on the latest episodes, both on return from
/// the picker and when saving. Keep the latest order unless the creator
/// moved episodes that are still in the series.
List<String> mergeSeriesEpisodes({
  required Set<String> current,
  required List<String> before,
  required List<String> after,
}) {
  final removed = before.toSet().difference(after.toSet());
  final kept = after.where(current.contains).toSet();
  final moved = !const IterableEquality<String>().equals(
    before.where(kept.contains),
    kept,
  );
  final remaining = current.difference(removed);
  if (!moved) return remaining.toList();
  return [...kept, ...remaining.difference(kept)];
}

/// The items of [series] once its episodes are arranged as [after].
///
/// [before] is the order the creator started from, so anything missing from
/// [after] is one they took out. When they moved none, the rest keep the order
/// the series has now; otherwise an episode another device added since then
/// goes last. One another device took out stays out. [removedAliases] are
/// other names the list may hold a removed episode by. Items that are not
/// episodes keep their place.
@visibleForTesting
List<String> arrangedSeriesItems(
  CuratedList series, {
  required List<String> before,
  required List<String> after,
  Set<String> removedAliases = const {},
}) {
  final episodes = series.seriesEpisodes.toSet();
  final arranged = mergeSeriesEpisodes(
    current: episodes,
    before: before,
    after: after,
  ).iterator;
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
    required ResolveRemovedAliases? resolveRemovedAliases,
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
        // A relay can add an older event ID after the editor opened.
        // Resolve against the revision we are actually going to change.
        var removedAliases = const <String>{};
        if (resolveRemovedAliases != null) {
          removedAliases = await resolveRemovedAliases(current);
          if (!_isCurrent(owner) ||
              getListById(series.authorScopedId) != current) {
            return false;
          }
        }
        final items = arrangedSeriesItems(
          current,
          before: before,
          after: after,
          removedAliases: removedAliases,
        );
        // An offline save counts only once durable. An explicit refusal
        // cannot become a success just because the local order matches.
        if (current.localEditDraft?.relayBlocked == true) return false;
        bool isStored() => const ListEquality<String>().equals(
          items,
          _cacheStore.acknowledgedList(current.authorScopedId)?.videoEventIds,
        );
        if (const ListEquality<String>().equals(items, current.videoEventIds) &&
            isStored()) {
          return true;
        }
        var rejected = false;
        try {
          if (await _commitListMutation(
            current.copyWith(videoEventIds: items, updatedAt: clock.now()),
            confirmed: true,
            rollbackOnStorageError: true,
            onPublicationRejected: ({required blocked}) => rejected = true,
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
          // The initial save may already have succeeded before a later
          // publish or pending-republish write threw.
        }
        return savedLocally = !rejected && _isCurrent(owner) && isStored();
      },
      allowOfflineDraft: true,
      cancelled: false,
    );
    if (savedLocally) await _forgetSeriesLookup('30005:$owner:${series.id}');
    return saved;
  }
}
