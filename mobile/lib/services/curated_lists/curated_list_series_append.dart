// ABOUTME: Appends published episodes to a series their creator owns. A relay
// ABOUTME: that never answers leaves the episodes saved for a retry.

part of '../curated_list_service.dart';

/// Drops the cached lookup copy of the series at [seriesCoordinate]
/// (`30005:<pubkey>:<d-tag>`), so the next lookup reads relays.
typedef ForgetCachedSeries = Future<void> Function(String seriesCoordinate);

/// What [CuratedListService.appendToSeries] or
/// [CuratedListService.appendAllToSeries] did, to every episode it was given.
sealed class SeriesAppendResult {
  const SeriesAppendResult();
}

/// The episode is in [series], which is saved on this device and which a
/// relay accepted. A new episode is the last one.
final class SeriesEpisodeAppended extends SeriesAppendResult {
  const SeriesEpisodeAppended(this.series);

  final CuratedList series;
}

/// The episode is in [series] as saved on this device, but this device has
/// not recorded a relay accepting it. The row keeps
/// [CuratedList.pendingRepublish] or a local edit draft, which the next sync
/// publishes, so a published video is not failed for its series. A new
/// episode is the last one. Appending it again before a relay accepts it
/// gives this result again, and publishes nothing.
final class SeriesEpisodeAppendedLocally extends SeriesAppendResult {
  const SeriesEpisodeAppendedLocally(this.series);

  final CuratedList series;
}

/// [series] held the episode in the last revision this device knows a relay
/// accepted, so this append published nothing.
final class SeriesEpisodeAlreadyInSeries extends SeriesAppendResult {
  const SeriesEpisodeAlreadyInSeries(this.series);

  final CuratedList series;
}

/// This device holds no public series by that id that the signed-in account
/// owns: the list is missing, is not a series, is private, or is someone
/// else's.
final class SeriesAppendSeriesUnavailable extends SeriesAppendResult {
  const SeriesAppendSeriesUnavailable({this.mayStillArrive = false});

  /// Whether the series may only be missing because the account's lists could
  /// not be read from the relays in full yet. An account switch clears the
  /// saved lists, so right after switching back every series is missing.
  final bool mayStillArrive;
}

/// The episode is not a `34236:<pubkey>:<d-tag>` address by the signed-in
/// account, so it cannot be an episode of that account's series.
final class SeriesAppendInvalidEpisode extends SeriesAppendResult {
  const SeriesAppendInvalidEpisode();
}

/// No account is signed in, so nothing was changed.
final class SeriesAppendUnauthenticated extends SeriesAppendResult {
  const SeriesAppendUnauthenticated();
}

/// The episode was not appended: the cache was unavailable or awaiting
/// recovery, the series could not be read safely or changed, or the account
/// changed. If the service stops or the account changes mid-append, the
/// episode may already be saved, or accepted by a relay. If saving throws,
/// it may still be in this device's unsaved copy of the series.
final class SeriesAppendFailed extends SeriesAppendResult {
  const SeriesAppendFailed({this.relayBlocked = false});

  /// A moderation refusal also stops the video publisher's append retry.
  final bool relayBlocked;
}

extension _CuratedListSeriesAppend on CuratedListService {
  Future<SeriesAppendResult> _appendToSeries(
    String seriesId,
    List<String> episodeCoordinates,
  ) async {
    final owner = _relayGateway.currentAuthenticatedPubkey();
    if (owner == null) {
      _logAppendFailed(seriesId, episodeCoordinates);
      return const SeriesAppendFailed();
    }
    if (episodeCoordinates.isEmpty ||
        !episodeCoordinates.every((episode) => _isEpisodeBy(owner, episode))) {
      return const SeriesAppendInvalidEpisode();
    }
    if (getListById(seriesId) == null && !_hasSyncedWithRelays) {
      // Startup reads the lists once. If that read was cut short, as when the
      // device was offline after an account switch, nothing else repeats it.
      await _syncWithRelays();
      if (!_isCurrent(owner)) {
        _logAppendFailed(seriesId, episodeCoordinates);
        return const SeriesAppendFailed();
      }
    }
    final series = getListById(seriesId);
    if (series == null) {
      if (!_hasSyncedWithRelays) {
        return const SeriesAppendSeriesUnavailable(mayStillArrive: true);
      }
      if (!seriesId.startsWith('$owner:') || seriesId == '$owner:') {
        return const SeriesAppendSeriesUnavailable();
      }
    } else if (series.localEditDraft?.relayBlocked == true) {
      return const SeriesAppendFailed(relayBlocked: true);
    } else if (!_isSeriesOwnedBy(owner, series)) {
      return const SeriesAppendSeriesUnavailable();
    }

    // A relay can cap the account's lists and still send EOSE. Check the
    // signed series coordinate before treating an uncached series as gone.
    final authorScopedId = series?.authorScopedId ?? seriesId;
    final result = await _serializeListOperation<SeriesAppendResult>(
      authorScopedId,
      () => _appendEpisodes(authorScopedId, episodeCoordinates, owner),
      readUncachedOwnedList: true,
      // A relay that cannot be read keeps the episodes as a local draft,
      // which the next sync publishes.
      allowOfflineDraft: true,
      cancelled: const SeriesAppendFailed(),
    );
    switch (result) {
      case SeriesEpisodeAppendedLocally():
        await _forgetSeriesLookup('30005:$authorScopedId');
      case SeriesAppendFailed():
        _logAppendFailed(authorScopedId, episodeCoordinates);
      case SeriesEpisodeAppended() ||
          SeriesEpisodeAlreadyInSeries() ||
          SeriesAppendSeriesUnavailable() ||
          SeriesAppendInvalidEpisode() ||
          SeriesAppendUnauthenticated():
        break;
    }
    return result;
  }

  /// Reads the account's lists from the relays unless this session already
  /// did, joining such a read that is still running.
  Future<void> _syncWithRelays() =>
      _relaySync ??= fetchUserListsFromRelays().whenComplete(() {
        _relaySync = null;
      });

  /// Most of the gates a failed append stops at log nothing, and the publish
  /// flow carries on past it.
  void _logAppendFailed(String seriesId, List<String> episodeCoordinates) {
    Log.warning(
      'Not appended to series $seriesId: ${episodeCoordinates.join(', ')}',
      name: 'CuratedListService',
      category: LogCategory.system,
    );
  }

  /// Runs in the series' mutation queue, after its relay read.
  Future<SeriesAppendResult> _appendEpisodes(
    String authorScopedId,
    List<String> episodeCoordinates,
    String owner,
  ) async {
    if (!_isCurrent(owner)) return const SeriesAppendFailed();
    final series = getListById(authorScopedId);
    if (series == null || !_isSeriesOwnedBy(owner, series)) {
      return const SeriesAppendSeriesUnavailable();
    }
    final missing = {...episodeCoordinates}.difference({
      ...series.videoEventIds,
    });
    if (missing.isEmpty) {
      // An episode no relay has yet gets the first append's answer. A series
      // held as a conflict never gets here: its relay evidence stops the
      // operation first.
      return episodeCoordinates.any(
            (episode) => _holdsOnThisDeviceOnly(series, episode),
          )
          ? _appendedLocally(authorScopedId, episodeCoordinates, series)
          : SeriesEpisodeAlreadyInSeries(series);
    }

    final appended = series.copyWith(
      videoEventIds: [...series.videoEventIds, ...missing],
      updatedAt: clock.now(),
    );
    SeriesAppendFailed? rejection;
    final bool accepted;
    try {
      accepted = await _commitListMutation(
        appended,
        confirmed: true,
        onPublicationRejected: ({required blocked}) {
          rejection = SeriesAppendFailed(relayBlocked: blocked);
        },
      );
    } on Object catch (error, stackTrace) {
      // A series that cannot be changed must not fail the video's publish.
      Log.error(
        'Appending ${missing.join(', ')} to series $authorScopedId failed',
        name: 'CuratedListService',
        category: LogCategory.system,
        error: error,
        stackTrace: stackTrace,
      );
      return rejection ?? const SeriesAppendFailed();
    }
    if (rejection != null || !_isCurrent(owner)) {
      return rejection ?? const SeriesAppendFailed();
    }
    final current = getListById(authorScopedId);
    if (accepted && current != null) return SeriesEpisodeAppended(current);
    return _appendedLocally(authorScopedId, episodeCoordinates, current);
  }

  /// Only what this device durably saved counts as appended locally: a save
  /// that throws can leave the episode in the copy in memory alone.
  SeriesAppendResult _appendedLocally(
    String authorScopedId,
    List<String> episodeCoordinates,
    CuratedList? current,
  ) {
    final saved = _cacheStore.acknowledgedList(authorScopedId);
    if (saved == null ||
        saved.hasRelayConflict ||
        !episodeCoordinates.every(saved.videoEventIds.contains)) {
      return const SeriesAppendFailed();
    }
    return SeriesEpisodeAppendedLocally(current ?? saved);
  }

  /// Whether no relay is known to hold [episodeCoordinate] in [series]: a
  /// pending edit added it after the revision a relay last accepted, which is
  /// the edit's baseline, or the series as a whole waits to be republished.
  bool _holdsOnThisDeviceOnly(CuratedList series, String episodeCoordinate) {
    final draft = series.localEditDraft;
    if (draft == null) return series.pendingRepublish;
    return !draft.baseline.videoEventIds.contains(episodeCoordinate);
  }

  /// Whether [coordinate] addresses a kind-34236 video by [owner], the only
  /// kind of reference [CuratedList.seriesEpisodes] counts as an episode.
  bool _isEpisodeBy(String owner, String coordinate) {
    final prefix = '${NIP71VideoKinds.addressableShortVideo}:$owner:';
    return coordinate.length > prefix.length && coordinate.startsWith(prefix);
  }

  /// Whether [list] is a public series [owner] owns: a private one seals its
  /// episodes, so no lookup could resolve them.
  bool _isSeriesOwnedBy(String owner, CuratedList list) =>
      list.isSeries && list.isPublic && list.pubkey == owner;

  bool _canTakeEpisodes(String seriesId) {
    final owner = _relayGateway.currentAuthenticatedPubkey();
    final series = getListById(seriesId);
    return owner != null &&
        series != null &&
        _isSeriesOwnedBy(owner, series) &&
        _canCommitTo(series);
  }

  /// The series [_saveLists] is about to remove or give another relay revision,
  /// published here or read from a relay. A lookup can hold the revision that
  /// goes, also when the new one is an ordinary list.
  List<String> _replacedSeriesRevisions() {
    final current = {for (final list in _lists) list.authorScopedId: list};
    return [
      for (final saved in _cacheStore.acknowledgedLists)
        if (current[saved.authorScopedId] case final list
            when (saved.isSeries || (list?.isSeries ?? false)) &&
                (list == null || list.nostrEventId != saved.nostrEventId))
          '30005:${saved.authorScopedId}',
    ];
  }

  Future<void> _forgetSeriesLookup(String seriesCoordinate) async {
    final forget = _forgetCachedSeries;
    if (forget == null) return;
    try {
      await forget(seriesCoordinate);
    } on Object catch (error, stackTrace) {
      // Reaching the repository can throw while its provider fails to build.
      // The series is changed either way, and a stale lookup copy expires
      // with its TTL.
      Log.error(
        'Forgetting the cached series $seriesCoordinate failed',
        name: 'CuratedListService',
        category: LogCategory.system,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
