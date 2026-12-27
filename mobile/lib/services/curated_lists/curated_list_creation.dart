// ABOUTME: Creates owned curated lists and series. A list stays on the device
// ABOUTME: when no relay takes it; a series is kept only once one accepts it.

part of '../curated_list_service.dart';

/// The tag that marks a curated list as a series (#8105).
const _seriesMarker = ['series', 'true'];

/// What [CuratedListService.createSeries] did.
sealed class SeriesCreationResult {
  const SeriesCreationResult();
}

/// A relay accepted the new [series], and it is saved on this device.
final class SeriesCreated extends SeriesCreationResult {
  const SeriesCreated(this.series);

  final CuratedList series;
}

/// No account is signed in, so nothing was created.
final class SeriesCreationUnauthenticated extends SeriesCreationResult {
  const SeriesCreationUnauthenticated();
}

/// The series could not be signed, or no relay confirmed it. No local row
/// was created for the send.
final class SeriesCreationRejected extends SeriesCreationResult {
  const SeriesCreationRejected();
}

/// The draft must save a replacement address before trying to publish again.
final class SeriesCreationAddressDeleted extends SeriesCreationResult {
  const SeriesCreationAddressDeleted();
}

/// The cache was unavailable, the account changed, or a relay accepted the
/// series but this device could not save it. Relay sync can recover an
/// accepted series.
final class SeriesCreationFailed extends SeriesCreationResult {
  const SeriesCreationFailed();
}

extension _CuratedListCreation on CuratedListService {
  /// Queues [CuratedListService.createSeries] behind other list creations.
  Future<SeriesCreationResult> _queueSeriesCreation(
    String name,
    String? description,
    List<String> tags,
    SeriesCreationAddress? address, {
    required bool freshAddress,
  }) async {
    if (!_authService.isAuthenticated ||
        _authService.currentPublicKeyHex?.isNotEmpty != true) {
      return const SeriesCreationUnauthenticated();
    }
    return _serializeListOperation(
      CuratedListService._createListOperationId,
      () => _createSeries(
        name,
        description,
        tags,
        address,
        freshAddress: freshAddress,
      ),
      cancelled: const SeriesCreationFailed(),
    );
  }

  /// A series is an empty, public, manually ordered list carrying the series
  /// marker. Its random coordinate can be published without reading relays
  /// first or replacing a list created on another device at the same time.
  ///
  /// Reconcile a retry at its saved [address] before applying any edits.
  /// If the relays have no copy, resend the original request at that address.
  Future<SeriesCreationResult> _createSeries(
    String name,
    String? description,
    List<String> tags,
    SeriesCreationAddress? address, {
    required bool freshAddress,
  }) async {
    final owner = _relayGateway.currentAuthenticatedPubkey();
    if (owner == null) return const SeriesCreationFailed();
    // Never rotate a deleted address here. Only the caller can persist a
    // replacement before a relay accepts it and the local list write fails.
    if (address != null && _cacheStore.wasListDeleted(owner, address.listId)) {
      return const SeriesCreationAddressDeleted();
    }
    final listId = address?.listId ?? const Uuid().v4();
    // The new series' authorScopedId, which its later operations queue on.
    final authorScopedId = '$owner:$listId';
    return _serializeListOperation(
      authorScopedId,
      () async {
        // An earlier try reached a relay, and this device has the series now.
        final accepted = getListById(authorScopedId);
        return accepted != null
            ? _reuseSeries(
                accepted,
                name,
                description: description,
                tags: tags,
                owner: owner,
              )
            : _createAndPublishSeries(
                name,
                description: description,
                tags: tags,
                owner: owner,
                listId: listId,
                createdAt: address?.createdAt,
              );
      },
      // A relay may have accepted the first send before the local save
      // failed. A renamed retry must not replace its episodes with an empty list.
      readUncachedOwnedList: address != null && !freshAddress,
      allowOfflineDraft: true,
      cancelled: const SeriesCreationFailed(),
    );
  }

  /// Keeps [accepted], which an earlier try created, under the name,
  /// description and tags the creator asks for now.
  Future<SeriesCreationResult> _reuseSeries(
    CuratedList accepted,
    String name, {
    required String? description,
    required List<String> tags,
    required String owner,
  }) async {
    if (!_isSeriesOwnedBy(owner, accepted)) return const SeriesCreationFailed();
    final isUnchanged =
        accepted.name == name &&
        (accepted.description ?? '') == (description ?? '') &&
        const ListEquality<String>().equals(accepted.tags, tags);
    if (!isUnchanged) {
      // A change no relay takes now stays saved here for the next sync.
      await _commitListMutation(
        accepted.copyWith(
          name: name,
          description: description,
          clearDescription: description == null,
          tags: tags,
          updatedAt: clock.now(),
        ),
        confirmed: true,
      );
    }
    return _saveCreatedSeries(accepted.authorScopedId, owner);
  }

  Future<SeriesCreationResult> _createAndPublishSeries(
    String name, {
    required String? description,
    required List<String> tags,
    required String owner,
    required String listId,
    required int? createdAt,
  }) async {
    if (!isReadyForMutations || !_isCurrent(owner)) {
      return const SeriesCreationFailed();
    }
    final now = clock.now();
    final series = CuratedList(
      id: listId,
      name: name,
      description: description,
      tags: tags,
      videoEventIds: const [],
      pubkey: owner,
      createdAt: now,
      updatedAt: now,
      playOrder: PlayOrder.manual,
      preservedTags: const [_seriesMarker],
    );
    if (!_relayEvidence.allows(series)) return const SeriesCreationFailed();

    final Event? event;
    try {
      final sentAt =
          createdAt ?? _publishClock.next(ownerPubkey: owner, listId: listId);
      _publishClock.observeRevision(
        ownerPubkey: owner,
        listId: listId,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(sentAt * 1000),
      );
      event = await _relayGateway.signList(
        series,
        ownerPubkey: owner,
        createdAt: () => sentAt,
      );
      if (!isReadyForMutations ||
          !_isCurrent(owner) ||
          !_relayEvidence.allows(series)) {
        return const SeriesCreationFailed();
      }
      if (event == null || !_matchesSeriesEvent(event, series, sentAt)) {
        return const SeriesCreationRejected();
      }
      final outcome = await _nostrService.publishEventAwaitOk(event);
      if (!_isCurrent(owner)) return const SeriesCreationFailed();
      if (!outcome.acceptedByAny) return const SeriesCreationRejected();
    } on Object catch (error) {
      Log.warning(
        'Series publication failed (${error.runtimeType})',
        name: 'CuratedListService',
        category: LogCategory.system,
      );
      return _isCurrent(owner)
          ? const SeriesCreationRejected()
          : const SeriesCreationFailed();
    }

    if (!isReadyForMutations || !_isCurrent(owner)) {
      return const SeriesCreationFailed();
    }
    // Only confirmed rows enter the cache. Relay sync may already have
    // observed this event, so preserve any version it has merged.
    if (getListById(series.authorScopedId) == null) {
      final signedAt = event.createdAtDateTime;
      _lists.add(
        series.copyWith(
          nostrEventId: event.id,
          updatedAt: signedAt.isAfter(now) ? signedAt : now,
        ),
      );
    }
    return _saveCreatedSeries(series.authorScopedId, owner);
  }

  Future<SeriesCreationResult> _saveCreatedSeries(
    String authorScopedId,
    String owner,
  ) async {
    if (!await _saveLists() || !_isCurrent(owner)) {
      return const SeriesCreationFailed();
    }
    final saved = getListById(authorScopedId);
    if (saved == null || !saved.isSeries || saved.nostrEventId == null) {
      return const SeriesCreationFailed();
    }
    return SeriesCreated(saved);
  }

  /// Only the intended event can prove that this new coordinate was accepted.
  bool _matchesSeriesEvent(Event event, CuratedList series, int createdAt) {
    final tags = CuratedListConverter.toEventTags(series);
    const equality = DeepCollectionEquality();
    return event.kind == 30005 &&
        event.createdAt == createdAt &&
        // The content signList writes for a public list (empty per NIP-51).
        event.content.isEmpty &&
        (equality.equals(event.tags, tags) ||
            equality.equals(event.tags, [...tags, Nip89ClientTag.tag])) &&
        event.isValid &&
        event.isSigned;
  }

  Future<CuratedList?> _createList({
    required String name,
    bool duringInitialization = false,
    String? id,
    String? description,
    String? imageUrl,
    bool isPublic = true,
    List<String> tags = const [],
    bool isCollaborative = false,
    List<String> allowedCollaborators = const [],
    String? thumbnailEventId,
    PlayOrder playOrder = PlayOrder.chronological,
  }) async {
    try {
      if (!hasValidCuratedListVisibility(isPublic, isCollaborative)) {
        Log.warning(
          'Cannot create a private collaborative list - private items are '
          'encrypted to the owner only',
          name: 'CuratedListService',
          category: LogCategory.system,
        );
        return null;
      }

      if (!isCurrentSession || recoveryNeedsRepair) return null;
      final now = clock.now();
      final listId = id ?? _cacheIndex.nextLocalId(now);
      final ownerPubkey = _relayGateway.currentAuthenticatedPubkey();

      final newList = CuratedList(
        id: listId,
        name: name,
        description: description,
        imageUrl: imageUrl,
        videoEventIds: const [],
        pubkey: ownerPubkey,
        createdAt: now,
        updatedAt: now,
        isPublic: isPublic,
        tags: tags,
        isCollaborative: isCollaborative,
        allowedCollaborators: allowedCollaborators,
        thumbnailEventId: thumbnailEventId,
        playOrder: playOrder,
      );

      if (!_defaultAuthority.authorizeCreation(newList)) return null;
      if (ownerPubkey != null) {
        if (_cacheStore.wasListDeleted(ownerPubkey, listId) &&
            !await _recovery.retirePermissions(ownerPubkey, listId)) {
          return null;
        }
        await _cacheStore.forgetListDeletion(ownerPubkey, listId);
      }

      _lists.add(newList);
      if (!await _saveLists()) {
        _lists.remove(newList);
        notifyListeners();
        if (duringInitialization) {
          throw const CuratedCacheWriteException(
            CuratedCacheWriteStatus.storageRejected,
          );
        }
        return null;
      }

      final targetId = ownerPubkey == null ? listId : newList.authorScopedId;
      if (_authService.isAuthenticated) {
        if (duringInitialization) {
          await _publishListToNostr(
            newList,
            confirmed: true,
            duringInitialization: true,
          );
        } else {
          await _serializeListOperation(targetId, () async {
            final current = getListById(targetId);
            if (current == null || current.nostrEventId != null) return;
            await _publishListToNostr(current, confirmed: true);
          });
        }
      }

      Log.info(
        'Created new curated list: $name ($listId)',
        name: 'CuratedListService',
        category: LogCategory.system,
      );

      return isCurrentSession ? getListById(targetId) ?? newList : null;
    } catch (e) {
      Log.error(
        'Failed to create curated list: $e',
        name: 'CuratedListService',
        category: LogCategory.system,
      );
      if (duringInitialization) rethrow;
      return null;
    }
  }
}
