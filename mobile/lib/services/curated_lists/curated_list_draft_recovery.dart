// ABOUTME: Coordinates guarded draft mutations and explicit relay conflict recovery.
// ABOUTME: Keeps user intent through offline reads without authorizing stale sends.

part of '../curated_list_service.dart';

final _scopedListIdPattern = RegExp('^[0-9a-fA-F]{64}:');

extension _CuratedListDraftRecovery on CuratedListService {
  /// Resolves the canonical per-list operation lane key so mutations on an
  /// owned or unpublished local list share one lane with relay sync merges.
  String _operationLaneId(String listId, {required String? owner}) {
    if (listId == CuratedListService._createListOperationId) return listId;
    final existing = getListById(listId);
    if (existing != null) {
      if (existing.pubkey == null &&
          owner != null &&
          !isSubscribedToList(existing.id)) {
        return '$owner:${existing.id}';
      }
      return existing.authorScopedId;
    }
    if (owner != null && !listId.startsWith('$owner:')) {
      if (listId.startsWith(':')) {
        final dTag = listId.substring(1);
        if (dTag.isNotEmpty && !isSubscribedToList(dTag)) {
          return '$owner:$dTag';
        }
        return listId;
      }
      if (!_scopedListIdPattern.hasMatch(listId)) {
        return '$owner:$listId';
      }
    }
    return listId;
  }

  Future<T> _serializeListOperation<T>(
    String listId,
    Future<T> Function() operation, {
    T? cancelled,
    bool recovering = false,
    bool allowOfflineDraft = false,
    bool allowSeries = true,
    bool readUncachedOwnedList = false,
    void Function(RelayGap gap)? onRelayGap,
  }) => _serializeListOperationWithLane<T>(
    listId,
    (_) => operation(),
    cancelled: cancelled,
    recovering: recovering,
    allowOfflineDraft: allowOfflineDraft,
    allowSeries: allowSeries,
    readUncachedOwnedList: readUncachedOwnedList,
    onRelayGap: onRelayGap,
  );

  Future<T> _serializeListOperationWithLane<T>(
    String listId,
    Future<T> Function(String laneId) operation, {
    T? cancelled,
    bool recovering = false,
    bool allowOfflineDraft = false,
    bool allowSeries = true,
    bool readUncachedOwnedList = false,
    void Function(RelayGap gap)? onRelayGap,
  }) {
    if (!isReadyForMutations) return Future.value(cancelled as T);
    final owner = _relayGateway.currentAuthenticatedPubkey();
    final laneId = _operationLaneId(listId, owner: owner);
    return _afterDraftRestoration(
      owner,
      () => _sessionLease.runListOperation(
        laneId,
        () async {
          if (!await _reconcileListBeforeMutation(
            listId,
            owner,
            activeLaneId: laneId,
            recovering: recovering,
            allowOfflineDraft: allowOfflineDraft,
            readUncachedOwnedList: readUncachedOwnedList,
            onRelayGap: onRelayGap,
          )) {
            return cancelled;
          }
          try {
            if (!allowSeries && getListById(listId)?.isSeries == true) {
              Log.info(
                'Not changing list $listId from Add to list: it is a series',
                name: 'CuratedListService',
                category: LogCategory.system,
              );
              return cancelled;
            }
            _supersededAcceptedPublications.remove(laneId);
            return await operation(laneId);
          } finally {
            _offlineListOperations.remove(listId);
          }
        },
        isCurrentOwner: () => isReadyForMutations && _isCurrent(owner),
        cancelled: cancelled,
      ),
      cancelled: cancelled as T,
    );
  }

  void _restoreList(CuratedList list) {
    final index = _lists.indexWhere(
      (item) => item.authorScopedId == list.authorScopedId,
    );
    if (index == -1) {
      _lists.add(list);
    } else {
      _lists[index] = list;
    }
    notifyListeners();
  }

  // Retaining intent grants no default-list publication authority. The normal
  // owner, evidence, permission-recovery and storage holds still apply.
  bool _canStageOfflineDraft(CuratedList list) =>
      isReadyForMutations &&
      _defaultAuthority.canMutate(list) &&
      !list.hasRelayConflict &&
      !list.hasPendingPermissionRecovery &&
      list.pubkey != null &&
      list.pubkey == _authService.currentPublicKeyHex &&
      !_recovery.needsPermissionRecovery(list, list.pubkey!) &&
      _relayEvidence.allows(list) &&
      _cacheStore.hasUnambiguousOwnerEvidence(list);

  /// Only an explicitly owned row or an unpublished local draft can change.
  /// Remembered owners may edit offline; relay signing still requires auth.
  bool _canMutateCachedList(CuratedList list) {
    if (!isReadyForMutations ||
        list.hasRelayConflict ||
        list.hasPendingPermissionDraft ||
        !_defaultAuthority.canMutate(list) ||
        !_relayEvidence.allows(list) ||
        !_cacheStore.hasUnambiguousOwnerEvidence(list)) {
      return false;
    }
    if (list.pubkey != null) {
      final owner = _authService.currentPublicKeyHex;
      return owner != null && owner.isNotEmpty && list.pubkey == owner;
    }
    return _isUnpublishedLocalList(list) &&
        (!_authService.isAuthenticated ||
            _relayGateway.currentAuthenticatedPubkey() != null);
  }

  /// Whether [_commitListMutation] can change [list]: it refuses one whose
  /// permissions wait to be synced or recovered.
  bool _canCommitTo(CuratedList list) {
    final owner = list.pubkey;
    return !recoveryNeedsRepair &&
        _canMutateCachedList(list) &&
        !list.hasPendingPermissionRecovery &&
        (owner == null || !_recovery.needsPermissionRecovery(list, owner));
  }

  /// Missing follow metadata is known empty; unreadable metadata is not proof
  /// that an ownerless row belongs to this account. Check both legacy aliases.
  bool _isUnpublishedLocalList(CuratedList list) {
    if (list.pubkey != null ||
        list.nostrEventId != null ||
        !_hasLoadedSubscriptionIds ||
        !_cacheStore.hasUnambiguousOwnerEvidence(list)) {
      return false;
    }
    // A local draft keeps its null coordinate for guests. Claiming it on
    // sign-in must not alias an already owned row, nor a duplicate local row.
    final owner = _relayGateway.currentAuthenticatedPubkey();
    final candidates = _lists.where(
      (cached) =>
          cached.id == list.id &&
          (cached.pubkey == null || cached.pubkey == owner),
    );
    if (candidates.length != 1) return false;
    final snapshot = readCuratedListSubscriptionSnapshot(
      preferences: _prefs,
      storageKey: CuratedListService.subscribedListsStorageKey,
      fallback: _subscribedListIds,
    );
    return snapshot.isReadable &&
        !snapshot.ids.contains(list.id) &&
        !snapshot.ids.contains(list.authorScopedId) &&
        !_subscribedListIds.contains(list.id) &&
        !_subscribedListIds.contains(list.authorScopedId) &&
        (owner == null ||
            _cacheStore.canClaimLocalList(list, '$owner:${list.id}'));
  }

  /// Saves [updatedList] and, while signed in, publishes it. True means it was
  /// sent, or with [confirmed] that a relay accepted it; signed out, only that
  /// it was saved. Signed in, an offline draft is saved but not sent, and
  /// returns false. A blocked draft waits for explicit recovery. With
  /// [queueUnsent] false it is saved only once a relay accepted it, so a
  /// failure or a closed app leaves nothing to replay. Editors that can
  /// discard the failed edit use [rollbackOnStorageError] to keep an
  /// unpersisted candidate out of the sync queue.
  Future<bool> _commitListMutation(
    CuratedList updatedList, {
    bool confirmed = false,
    bool queueUnsent = true,
    bool rollbackOnStorageError = false,
    void Function({required bool blocked})? onPublicationRejected,
  }) async {
    final listIndex = _lists.indexWhere(
      (list) => list.authorScopedId == updatedList.authorScopedId,
    );
    if (listIndex == -1) return false;

    final previous = _lists[listIndex];
    if (!_canCommitTo(previous)) return false;
    if (!updatedList.isPublic &&
        !_relayGateway.privateItemPayloadFits(updatedList)) {
      return false;
    }
    final ownedUpdate = updatedList
        .copyWith(
          pubkey:
              updatedList.pubkey ?? _relayGateway.currentAuthenticatedPubkey(),
        )
        .withoutLapsedCover();
    final owner = _relayGateway.currentAuthenticatedPubkey();
    _publishClock.observe(previous);
    final changesPermissions =
        CuratedListVisibility.fromList(previous) !=
        CuratedListVisibility.fromList(ownedUpdate);
    if (changesPermissions && !_authService.isAuthenticated) return false;
    final intent = _defaultAuthority.reserveMutation(previous, ownedUpdate);
    if (intent == null) return false;
    if (!queueUnsent) {
      final accepted = await _publishListToNostr(
        ownedUpdate,
        confirmed: true,
        saveBeforeSend: false,
      );
      if (!accepted) intent.rollback();
      return accepted;
    }
    final retainPermissions =
        _offlineListOperations.contains(previous.id) ||
        _offlineListOperations.contains(previous.authorScopedId);
    final draft = CuratedListDraftReconciler.stage(
      previous,
      retainPermissions
          ? ownedUpdate
          : ownedUpdate.copyWith(
              isPublic: previous.isPublic,
              isCollaborative: previous.isCollaborative,
              allowedCollaborators: previous.allowedCollaborators,
            ),
    );
    final locallySaved = ownedUpdate
        .stageVisibilityFrom(previous)
        .copyWith(
          localEditDraft: draft,
        );
    _lists[listIndex] = locallySaved;
    final bool stored;
    try {
      stored = await _saveLists(
        ownershipClaims: previous.pubkey == null && ownedUpdate.pubkey != null
            ? {ownedUpdate.authorScopedId: previous}
            : const {},
      );
    } on Object {
      // A thrown initial write must not leave an edit in the sync queue
      // after the creator discards it. Leave a newer or durable row alone.
      if (rollbackOnStorageError &&
          _isCurrent(owner) &&
          identical(getListById(locallySaved.authorScopedId), locallySaved) &&
          _cacheStore.acknowledgedList(locallySaved.authorScopedId) !=
              locallySaved) {
        intent.rollback();
        _restoreList(previous);
      }
      rethrow;
    }
    if (!stored) {
      intent.rollback();
      if (_isCurrent(owner) &&
          _prefs.getString(CuratedListService.listsStorageKey) != null &&
          getListById(previous.authorScopedId) == locallySaved) {
        _restoreList(
          owner == null ? previous : _recovery.recover(previous, owner),
        );
      }
      return false;
    }

    if (_offlineListOperations.contains(previous.id) ||
        _offlineListOperations.contains(previous.authorScopedId)) {
      return !_authService.isAuthenticated;
    }
    if (_authService.isAuthenticated &&
        !await _publishListToNostr(
          ownedUpdate.copyWith(localEditDraft: draft),
          confirmed: confirmed,
          onPublicationRejected: onPublicationRejected,
        )) {
      final currentIndex = _lists.indexWhere(
        (list) => list.authorScopedId == ownedUpdate.authorScopedId,
      );
      if (currentIndex != -1 && _lists[currentIndex] == locallySaved) {
        _lists[currentIndex] = _lists[currentIndex].copyWith(
          pendingRepublish: true,
        );
        await _saveLists();
      }
      return false;
    }
    return true;
  }

  /// Discards only this coordinate's pending edit, after a complete fresh read.
  /// Call only for an explicit owner action; startup and retries never adopt it.
  Future<bool> _discardLocalEditsAndAdoptRelay(String listId) {
    final original = getListById(listId);
    final owner = _relayGateway.currentAuthenticatedPubkey();
    if (!isReadyForMutations ||
        original == null ||
        owner == null ||
        original.pubkey != owner ||
        original.hasPendingPermissionRecovery ||
        !_cacheStore.hasUnambiguousOwnerEvidence(original) ||
        _recovery.needsPermissionRecovery(original, owner)) {
      return Future.value(false);
    }
    return _sessionLease.runListOperation<bool>(
      original.authorScopedId,
      () async {
        _supersededAcceptedPublications.remove(original.authorScopedId);
        final current = getListById(original.authorScopedId);
        if (current == null ||
            current != original ||
            current.pubkey != owner ||
            current.hasPendingPermissionRecovery ||
            _recovery.needsPermissionRecovery(current, owner)) {
          return false;
        }
        final cancel = Completer<void>();
        _relaySyncCancels.add(cancel);
        try {
          final snapshot = await _relayGateway.readOwnedListForMutation(
            owner,
            current.id,
            timeout: _relaySyncTimeout,
            cancelled: cancel.future,
          );
          if (!snapshot.completedNormally ||
              cancel.isCompleted ||
              !_isCurrent(owner) ||
              getListById(current.authorScopedId) != current) {
            return false;
          }
          final events = CuratedListConverter.latestRevisions(snapshot.events)
              .where(
                (event) =>
                    event.pubkey == owner &&
                    CuratedListConverter.extractDTag(event) == current.id,
              )
              .toList();
          final draft = current.localEditDraft;
          if (events.isEmpty &&
              draft != null &&
              (draft.relayBlocked ||
                  (current.nostrEventId == null &&
                      draft.baseline.nostrEventId == null)) &&
              _relayEvidence.allows(current) &&
              _defaultAuthority.canMutate(current)) {
            // No remote replacement exists (never published, or hidden by a
            // moderation address ban). The saved baseline is the only proven
            // copy for this explicit discard choice, and must not auto-replay.
            final replacement = draft.baseline.copyWith(
              createdAt: current.createdAt,
              pendingRepublish:
                  !draft.relayBlocked && draft.baseline.pendingRepublish,
              pendingPlaintextEventIds: current.pendingPlaintextEventIds,
              clearLocalEditDraft: true,
              hasRelayConflict: false,
            );
            _restoreList(replacement);
            if (!await _saveLists()) {
              if (_isCurrent(owner) &&
                  getListById(current.authorScopedId) == replacement) {
                _restoreList(current);
              }
              return false;
            }
            return _isCurrent(owner);
          }
          if (events.length != 1) return false;
          final event = events.single;
          if (!event.isValid ||
              !event.isSigned ||
              !await _relayEvidence.observe(event)) {
            return false;
          }
          final items = await _relayGateway.unsealItemTags(
            event,
            canRun: () => !cancel.isCompleted && _isCurrent(owner),
          );
          if (cancel.isCompleted ||
              !_isCurrent(owner) ||
              getListById(current.authorScopedId) != current ||
              _recovery.needsPermissionRecovery(current, owner) ||
              !_relayEvidence.decoded(event, items)) {
            return false;
          }
          _defaultAuthority.beginObservation(event);
          _defaultAuthority.observe(event, items);
          if (current.id == defaultListId &&
              !_defaultAuthority.hasReadableRevision(event)) {
            return false;
          }
          final decoded = CuratedListConverter.fromEvent(
            event,
            privateTags: items.tags,
            isPrivateEvent: items.status == UnsealItemTagsStatus.unsealed,
          );
          if (decoded == null ||
              decoded.authorScopedId != current.authorScopedId ||
              !hasValidCuratedListVisibility(
                decoded.isPublic,
                decoded.isCollaborative,
              )) {
            return false;
          }
          _publishClock.observe(decoded);
          final replacement = decoded.copyWith(
            createdAt: current.createdAt,
            pendingPlaintextEventIds: {
              ...current.pendingPlaintextEventIds,
              if (current.isPublic &&
                  !decoded.isPublic &&
                  current.nostrEventId != null)
                current.nostrEventId!,
            }.toList(),
          );
          _restoreList(replacement);
          if (!await _saveLists()) {
            if (_isCurrent(owner) &&
                getListById(current.authorScopedId) == replacement) {
              _restoreList(current);
            }
            return false;
          }
          if (!_isCurrent(owner)) return false;
          await _relayEvidence.reconciled([event]);
          if (!_isCurrent(owner)) return false;
          notifyListeners();
          return _relayEvidence.allows(replacement);
        } on Object catch (error, stackTrace) {
          Log.warning(
            'Not discarding local edits to list ${current.id}: '
            'adopting the relay version failed (${error.runtimeType})',
            name: 'CuratedListService',
            category: LogCategory.system,
            error: error,
            stackTrace: stackTrace,
          );
          return false;
        } finally {
          _relaySyncCancels.remove(cancel);
        }
      },
      isCurrentOwner: () => isReadyForMutations && _isCurrent(owner),
      cancelled: false,
    );
  }

  /// Leaves [existing] as it is when [decoded] is an earlier state of the
  /// revision already held here (see [CuratedListRelayMerger.isStaleRevision])
  /// or a revision this device recently replaced.
  ///
  /// Returns whether the revision was handled, so the caller merges nothing.
  bool _ignoredStaleRevision(
    CuratedList existing,
    CuratedList decoded,
    Event event,
    UnsealedItemTags items,
  ) {
    if (!CuratedListRelayMerger.isStaleRevision(existing, decoded) &&
        !_relayEvidence.wasReplaced(event.id)) {
      return false;
    }
    // A held revision only releases the list once decoded and reconciled.
    if (!_relayEvidence.decoded(event, items)) return true;
    final held = (existing.localEditDraft?.baseline ?? existing).nostrEventId;
    Log.info(
      'Ignoring relay revision ${event.id} of list ${existing.id}: an '
      'earlier state of revision $held already held here',
      name: 'CuratedListService',
      category: LogCategory.system,
    );
    // A row with no draft or unsent change is only flagged when the relay
    // returned an older revision; seeing it is merely behind settles that.
    if (existing.hasRelayConflict && existing.localEditDraft == null) {
      _restoreList(existing.copyWith(hasRelayConflict: false));
    }
    return true;
  }

  /// A conflict blocks every edit and sync of the list until the owner picks a
  /// version, so record which two revisions disagreed.
  void _warnRelayConflict(CuratedList existing, Event event) {
    final held = (existing.localEditDraft?.baseline ?? existing).nostrEventId;
    Log.warning(
      'List ${existing.id} conflicts with relay revision ${event.id} '
      '(held revision: $held, unsent changes: '
      '${existing.localEditDraft != null || existing.pendingRepublish})',
      name: 'CuratedListService',
      category: LogCategory.system,
    );
  }
}
