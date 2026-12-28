// ABOUTME: Coalesces curated-list relay syncs and serializes decoded relay
// ABOUTME: merges through each list's per-list operation lane (#7207).

part of '../curated_list_service.dart';

enum _RelayEventProcessOutcome {
  mergedInline,
  persistedInLane,
  skipped,
  failed,
}

extension _CuratedListRelaySync on CuratedListService {
  Future<void> _fetchUserListsFromRelays({bool force = false}) {
    if (!isReadyForMutations) return Future<void>.value();
    if (!isCurrentSession || !_authService.isAuthenticated) {
      Log.warning(
        'Cannot fetch lists from relays - user not authenticated',
        name: 'CuratedListService',
        category: LogCategory.system,
      );
      return Future<void>.value();
    }

    final userPubkey = _relayGateway.currentAuthenticatedPubkey();
    if (userPubkey == null) return Future<void>.value();

    final inFlight = _inFlightRelaySync;
    if (inFlight != null) {
      if (!inFlight.cancel.isCompleted) {
        if (!force) return inFlight.future;
        return _enqueueRelaySyncAfter(
          inFlight.future,
          userPubkey,
          force: true,
        );
      }
      if (_hasSyncedWithRelays && !force) {
        Log.debug(
          'Already synced with relays this session',
          name: 'CuratedListService',
          category: LogCategory.system,
        );
        return Future<void>.value();
      }
      // The active pass was cancelled (e.g. suspend + resume) and is winding
      // down. Wait for it to finish rather than overlapping or dropping this
      // post-resume request.
      return _enqueueRelaySyncAfter(
        inFlight.future,
        userPubkey,
        force: force,
      );
    }

    if (_hasSyncedWithRelays && !force) {
      Log.debug(
        'Already synced with relays this session',
        name: 'CuratedListService',
        category: LogCategory.system,
      );
      return Future<void>.value();
    }

    return _startRelaySync(userPubkey);
  }

  Future<void> _startRelaySync(String userPubkey) {
    final done = Completer<void>();
    final sync = done.future;
    final cancel = Completer<void>();
    final entry = (future: sync, cancel: cancel);
    // Mark in-flight synchronously before any relay call or await so even
    // re-entrant callers coalesce behind this pass.
    _inFlightRelaySync = entry;
    _relaySyncCancels.add(cancel);
    unawaited(() async {
      try {
        await _runRelaySync(userPubkey, cancel);
      } finally {
        _relaySyncCancels.remove(cancel);
        if (identical(_inFlightRelaySync, entry)) {
          _inFlightRelaySync = null;
        }
        if (!done.isCompleted) done.complete();
      }
    }());
    return sync;
  }

  Future<void> _enqueueRelaySyncAfter(
    Future<void> inFlight,
    String requestedOwner, {
    required bool force,
  }) {
    final existing = _queuedForcedRelaySync;
    if (existing != null &&
        !existing.cancel.isCompleted &&
        identical(existing.after, inFlight)) {
      if (force) existing.markForced();
      return existing.future;
    }

    final done = Completer<void>();
    final queued = done.future;
    final cancel = Completer<void>();
    var forceRequested = force;
    final entry = (
      future: queued,
      after: inFlight,
      cancel: cancel,
      markForced: () => forceRequested = true,
    );
    _queuedForcedRelaySync = entry;
    _relaySyncCancels.add(cancel);
    unawaited(() async {
      try {
        await Future.any<void>([inFlight, cancel.future]);
        if (identical(_queuedForcedRelaySync, entry)) {
          _queuedForcedRelaySync = null;
        }
        if (cancel.isCompleted ||
            !isReadyForMutations ||
            !_isCurrent(requestedOwner)) {
          return;
        }
        // If another fresh pass started in the microtask between [inFlight]
        // completing and this continuation running, it is already newer than
        // our request, so join it instead of overlapping.
        final active = _inFlightRelaySync;
        if (active != null && !active.cancel.isCompleted) {
          await active.future;
          return;
        }
        if (!forceRequested && _hasSyncedWithRelays) return;
        await _startRelaySync(requestedOwner);
      } finally {
        _relaySyncCancels.remove(cancel);
        if (identical(_queuedForcedRelaySync, entry)) {
          _queuedForcedRelaySync = null;
        }
        if (!done.isCompleted) done.complete();
      }
    }());
    return queued;
  }

  Future<void> _runRelaySync(
    String userPubkey,
    Completer<void> cancel,
  ) async {
    try {
      final snapshot = await _relayGateway.readOwnedLists(
        userPubkey,
        timeout: _relaySyncTimeout,
        cancelled: cancel.future,
        onEventObserved: (event) {
          if (!cancel.isCompleted && _isCurrent(userPubkey)) {
            _defaultAuthority.beginObservation(event);
            unawaited(_relayEvidence.observe(event));
          }
        },
      );
      final receivedEvents = snapshot.events;
      if (cancel.isCompleted ||
          !isReadyForMutations ||
          !_isCurrent(userPubkey)) {
        return;
      }
      // Merge recovery only for this active owner, and persist before backfill.
      if (receivedEvents.isNotEmpty &&
          !await _processReceivedListEvents(
            receivedEvents,
            isCurrentRead: () => !cancel.isCompleted,
            cancelled: cancel.future,
          )) {
        return;
      }
      if (cancel.isCompleted || !_isCurrent(userPubkey)) return;

      if (!snapshot.completedNormally) {
        Log.warning(
          'Relay sync was incomplete; partial events were merged but local '
          'lists will not be backfilled until a complete sync',
          name: 'CuratedListService',
          category: LogCategory.system,
        );
        return;
      }

      Log.info(
        '✅ Relay sync complete. Found ${receivedEvents.length} list events',
        name: 'CuratedListService',
        category: LogCategory.system,
      );

      // After the merge, so a list the relay already holds is not republished
      // from a stale local copy.
      if (await _backfillUnpublishedLists(
            isCurrentRead: () => !cancel.isCompleted,
          ) &&
          !cancel.isCompleted &&
          _isCurrent(userPubkey)) {
        _hasSyncedWithRelays = true;
      }
    } catch (e) {
      Log.error(
        'Failed to fetch lists from relays (${e.runtimeType})',
        name: 'CuratedListService',
        category: LogCategory.system,
      );
    }
  }

  /// Process list events received from relays.
  ///
  /// When [activeLaneId] is null (background or forced relay sync), each
  /// decoded list merge, recovery pass, cache save, and evidence reconciliation
  /// runs inside that list's operation lane so relay merges cannot interleave
  /// with in-flight mutations on the same list.
  ///
  /// When [activeLaneId] is non-null (a pre-mutation reconciliation or retry
  /// already holding that list's lane), an event for that lane merges inline
  /// without re-entering the lane.
  Future<bool> _processReceivedListEvents(
    List<Event> events, {
    required bool Function() isCurrentRead,
    String? activeLaneId,
    Future<void>? cancelled,
  }) async {
    final currentOwner = _relayGateway.currentAuthenticatedPubkey();
    final latest = CuratedListConverter.latestRevisions(
      events
          .where(
            (event) =>
                CuratedListConverter.extractDTag(event) !=
                    CuratedListService.defaultListId ||
                _defaultAuthority.authenticates(event, currentOwner),
          )
          .toList(),
    );

    Log.debug(
      'Processing ${latest.length} unique lists from relays',
      name: 'CuratedListService',
      category: LogCategory.system,
    );

    final inlineEvents = <Event>[];
    final inlineScopedIds = <String>{};
    final inlineSupersededScopedIds = <String>{};

    // Process each unique list
    for (final event in latest) {
      if (!isCurrentRead() || !isCurrentSession) return false;
      final dTag = CuratedListConverter.extractDTag(event);
      final scopedId = dTag == null ? null : '${event.pubkey}:$dTag';
      final hadSuperseded =
          scopedId != null &&
          _supersededAcceptedPublications.containsKey(scopedId);
      final outcome = await _processListEvent(
        event,
        isCurrentRead: isCurrentRead,
        activeLaneId: activeLaneId,
        cancelled: cancelled,
      );
      switch (outcome) {
        case _RelayEventProcessOutcome.failed:
          return false;
        case _RelayEventProcessOutcome.skipped:
        case _RelayEventProcessOutcome.persistedInLane:
          break;
        case _RelayEventProcessOutcome.mergedInline:
          inlineEvents.add(event);
          if (scopedId != null) {
            inlineScopedIds.add(scopedId);
            if (hadSuperseded &&
                !_supersededAcceptedPublications.containsKey(scopedId)) {
              inlineSupersededScopedIds.add(scopedId);
            }
          }
      }
    }

    final owner = _relayGateway.currentAuthenticatedPubkey();
    if (!isCurrentRead() || owner == null || !_isCurrent(owner)) return false;
    if (inlineEvents.isEmpty) return true;

    // Reattach minimal owner recovery synchronously before persisting, then
    // retire superseded recovery visibility only after durable cache save.
    final supersededRowsToCommit = <CuratedList>[];
    for (var i = 0; i < _lists.length; i++) {
      final scopedId = _lists[i].authorScopedId;
      if (inlineScopedIds.contains(scopedId)) {
        final recovered = _recovery.recover(_lists[i], owner);
        _lists[i] = recovered;
        if (inlineSupersededScopedIds.contains(scopedId)) {
          supersededRowsToCommit.add(recovered);
        }
      }
    }
    if (!await _saveLists() || !isCurrentRead() || !_isCurrent(owner)) {
      return false;
    }
    for (final persistedRow in supersededRowsToCommit) {
      await _recovery.visibilityCommitted(owner, persistedRow.id, persistedRow);
      if (!isCurrentRead() || !_isCurrent(owner)) return false;
    }
    await _relayEvidence.reconciled(inlineEvents);
    return isCurrentRead() && _isCurrent(owner);
  }

  /// Process a single list event from Nostr.
  ///
  /// Observation, evidence retention, and NIP-44 unsealing happen before
  /// entering the per-list operation lane so opaque or unreadable revisions
  /// immediately cancel in-flight signing/publishing without blocking on the
  /// lane. Decoded local-state merges run inside the target list's lane.
  Future<_RelayEventProcessOutcome> _processListEvent(
    Event event, {
    required bool Function() isCurrentRead,
    String? activeLaneId,
    Future<void>? cancelled,
  }) async {
    if (!isCurrentRead() || !isReadyForMutations) {
      return _RelayEventProcessOutcome.failed;
    }
    _defaultAuthority.beginObservation(event);
    try {
      final owner = _relayGateway.currentAuthenticatedPubkey();
      if (owner == null ||
          !await _relayEvidence.observe(event) ||
          !isCurrentRead() ||
          !_isCurrent(owner)) {
        return _RelayEventProcessOutcome.skipped;
      }
      final unsealedItemTags = await _relayGateway.unsealItemTags(
        event,
        canRun: () => isCurrentRead() && isCurrentSession,
      );
      if (!isCurrentRead() || !_isCurrent(owner)) {
        return _RelayEventProcessOutcome.failed;
      }
      if (unsealedItemTags.status == UnsealItemTagsStatus.failed ||
          (unsealedItemTags.status == UnsealItemTagsStatus.unsealed &&
              !unsealedItemTags.hasCompleteItemSnapshot) ||
          (unsealedItemTags.status == UnsealItemTagsStatus.notSealed &&
              CuratedListConverter.isEncryptedItemPayload(event.content))) {
        return _RelayEventProcessOutcome.skipped;
      }
      _defaultAuthority.observe(event, unsealedItemTags);
      if (!_relayEvidence.decoded(
        event,
        unsealedItemTags,
        recordDecoding: false,
      )) {
        return _RelayEventProcessOutcome.skipped;
      }
      if (CuratedListConverter.extractDTag(event) ==
              CuratedListService.defaultListId &&
          !_defaultAuthority.hasReadableRevision(event)) {
        return _RelayEventProcessOutcome.skipped;
      }
      final decoded = CuratedListConverter.fromEvent(
        event,
        privateTags: unsealedItemTags.tags,
        isPrivateEvent:
            unsealedItemTags.status == UnsealItemTagsStatus.unsealed,
      );
      if (decoded == null ||
          !hasValidCuratedListVisibility(
            decoded.isPublic,
            decoded.isCollaborative,
          )) {
        return _RelayEventProcessOutcome.skipped;
      }

      final laneId = decoded.authorScopedId;
      if (activeLaneId == laneId) {
        return _mergeDecodedListEvent(event, decoded, unsealedItemTags)
            ? _RelayEventProcessOutcome.mergedInline
            : _RelayEventProcessOutcome.skipped;
      }

      final laneFuture = _sessionLease
          .runListOperation<_RelayEventProcessOutcome>(
            laneId,
            () async {
              if (!isCurrentRead() ||
                  !isReadyForMutations ||
                  !_isCurrent(owner)) {
                return _RelayEventProcessOutcome.failed;
              }
              if (!_relayEvidence.decoded(
                    event,
                    unsealedItemTags,
                    recordDecoding: false,
                  ) ||
                  (decoded.id == CuratedListService.defaultListId &&
                      !_defaultAuthority.hasReadableRevision(event))) {
                return _RelayEventProcessOutcome.skipped;
              }
              final hadSupersededPublication = _supersededAcceptedPublications
                  .containsKey(decoded.authorScopedId);
              if (!_mergeDecodedListEvent(event, decoded, unsealedItemTags)) {
                return _RelayEventProcessOutcome.skipped;
              }
              final supersededConsumed =
                  hadSupersededPublication &&
                  !_supersededAcceptedPublications.containsKey(
                    decoded.authorScopedId,
                  );
              CuratedList? persistedSupersededRow;
              final idx = _lists.indexWhere(
                (row) => row.authorScopedId == decoded.authorScopedId,
              );
              if (idx != -1) {
                final recovered = _recovery.recover(_lists[idx], owner);
                _lists[idx] = recovered;
                if (supersededConsumed) {
                  persistedSupersededRow = recovered;
                }
              }
              if (!await _saveLists() ||
                  !isCurrentRead() ||
                  !_isCurrent(owner)) {
                return _RelayEventProcessOutcome.failed;
              }
              if (persistedSupersededRow != null) {
                await _recovery.visibilityCommitted(
                  owner,
                  persistedSupersededRow.id,
                  persistedSupersededRow,
                );
                if (!isCurrentRead() || !_isCurrent(owner)) {
                  return _RelayEventProcessOutcome.failed;
                }
              }
              await _relayEvidence.reconciled([event]);
              return isCurrentRead() && _isCurrent(owner)
                  ? _RelayEventProcessOutcome.persistedInLane
                  : _RelayEventProcessOutcome.failed;
            },
            isCurrentOwner: () =>
                isCurrentRead() && isReadyForMutations && _isCurrent(owner),
            cancelled: _RelayEventProcessOutcome.failed,
          );
      if (cancelled == null) return await laneFuture;
      return await Future.any<_RelayEventProcessOutcome>([
        laneFuture,
        cancelled.then((_) => _RelayEventProcessOutcome.failed),
      ]);
    } catch (e) {
      Log.error(
        'Failed to process list event ${event.id}: $e',
        name: 'CuratedListService',
        category: LogCategory.system,
      );
      return _RelayEventProcessOutcome.skipped;
    }
  }

  /// Applies a validated, decoded relay revision to local state.
  ///
  /// Must execute inside [decoded.authorScopedId]'s per-list operation lane.
  /// Returns true when local state or decoded relay evidence was updated and
  /// must be persisted and reconciled.
  bool _mergeDecodedListEvent(
    Event event,
    CuratedList decoded,
    UnsealedItemTags unsealedItemTags,
  ) {
    final existing = getListById(decoded.authorScopedId);
    if (existing != null &&
        _ignoredStaleRevision(existing, decoded, event, unsealedItemTags)) {
      return true;
    }
    final superseded = existing == null
        ? null
        : _supersededAcceptedPublications[existing.authorScopedId];
    final matchesSupersededTarget =
        superseded != null &&
        (superseded.competingEventId == null ||
            superseded.competingEventId == event.id);
    final newerThanAccepted =
        superseded != null &&
        (event.createdAt > superseded.createdAt ||
            (event.createdAt == superseded.createdAt &&
                event.id.compareTo(superseded.acceptedEventId) < 0));
    final supersededByIncoming = newerThanAccepted;
    void consumeSupersededIfMatched() {
      if (existing != null &&
          superseded != null &&
          (newerThanAccepted || matchesSupersededTarget)) {
        _supersededAcceptedPublications.remove(existing.authorScopedId);
      }
    }

    if (existing != null && existing.localEditDraft != null) {
      final target = _inFlightListTargets[existing.authorScopedId];
      final confirmsTarget =
          target != null &&
          event.isValid &&
          event.isSigned &&
          CuratedListRelayMerger.samePublicationValue(target, decoded);
      // An identical accepted baseline adds no new data and must not
      // rebuild an already-signing candidate or replace its reservation.
      if (target != null &&
          !confirmsTarget &&
          existing.localEditDraft!.baseline.nostrEventId == event.id) {
        _relayEvidence.decoded(event, unsealedItemTags);
        return true;
      }
      final draft = confirmsTarget
          ? CuratedListEditDraft(
              // This signed echo confirms the exact in-flight payload,
              // even if the previous row still had pending edits.
              baseline: decoded,
              desired: target,
            )
          : existing.localEditDraft!;
      final merged = CuratedListDraftReconciler.reconcile(
        draft,
        decoded,
        legacyDescription:
            decoded.isPublic && draft.desired.unresolvedDescription != null
            ? CuratedListConverter.legacyPublicDescriptionSource(event)
            : null,
      );
      if (merged == null) {
        final retained = target == null && !supersededByIncoming
            ? existing
            : decoded.copyWith(
                createdAt: existing.createdAt,
                localEditDraft: existing.localEditDraft,
                pendingPlaintextEventIds: {
                  ...existing.pendingPlaintextEventIds,
                  if (existing.isPublic &&
                      !decoded.isPublic &&
                      existing.nostrEventId != null)
                    existing.nostrEventId!,
                }.toList(),
              );
        consumeSupersededIfMatched();
        _warnRelayConflict(existing, event);
        _restoreList(retained.copyWith(hasRelayConflict: true));
        return true;
      }
      if (!_relayEvidence.decoded(event, unsealedItemTags)) return false;
      if (decoded.id == CuratedListService.defaultListId &&
          (!_defaultAuthority.hasReadableRevision(event) ||
              _defaultAuthority.reserveMutation(
                    decoded,
                    merged.localEditDraft!.desired,
                  ) ==
                  null)) {
        return false;
      }
      consumeSupersededIfMatched();
      _publishClock.observe(decoded);
      _restoreList(
        merged
            .stageVisibilityFrom(decoded)
            .copyWith(
              hasRelayConflict: false,
              createdAt: existing.createdAt,
              pendingPlaintextEventIds: {
                ...existing.pendingPlaintextEventIds,
                if (existing.isPublic &&
                    !decoded.isPublic &&
                    existing.nostrEventId != null)
                  existing.nostrEventId!,
              }.toList(),
            ),
      );
      return true;
    }
    if (existing != null &&
        supersededByIncoming &&
        (existing.pendingRepublish ||
            existing.nostrEventId == superseded.acceptedEventId) &&
        existing.unresolvedDescription == null &&
        existing.nostrEventId != event.id) {
      if (!_relayEvidence.decoded(event, unsealedItemTags)) return false;
      if (decoded.id == CuratedListService.defaultListId &&
          !_defaultAuthority.hasReadableRevision(event)) {
        return false;
      }
      consumeSupersededIfMatched();
      _publishClock.observe(decoded);
      if (decoded.id == CuratedListService.defaultListId &&
          _cacheStore.wasDefaultListDeleted()) {
        return true;
      }
      final plaintextIds = <String>{
        ...existing.pendingPlaintextEventIds,
        if (existing.isPublic &&
            !decoded.isPublic &&
            existing.nostrEventId != null)
          existing.nostrEventId!,
      };
      _restoreList(
        decoded.copyWith(
          createdAt: existing.createdAt,
          pendingPlaintextEventIds: plaintextIds.toList(growable: false),
        ),
      );
      return true;
    }
    if (existing != null &&
        CuratedListRelayMerger.hasConflictingPendingRevision(
          existing,
          decoded,
          publicationInFlight:
              _inFlightListPublications.contains(existing.authorScopedId) ||
              supersededByIncoming,
        )) {
      consumeSupersededIfMatched();
      _warnRelayConflict(existing, event);
      _restoreList(existing.copyWith(hasRelayConflict: true));
      return true;
    }
    if (!_relayEvidence.decoded(event, unsealedItemTags)) return false;
    if (decoded.id == CuratedListService.defaultListId &&
        !_defaultAuthority.hasReadableRevision(event)) {
      return false;
    }
    consumeSupersededIfMatched();
    if (existing?.hasRelayConflict == true) {
      _restoreList(existing!.copyWith(hasRelayConflict: false));
    }
    CuratedListRelayMerger(
      lists: _lists,
      store: _cacheStore,
      subscribedListIds: _subscribedListIds,
      isSubscribedToList: isSubscribedToList,
      defaultListId: CuratedListService.defaultListId,
      onParsedList: _publishClock.observe,
      now: clock.now,
    ).merge(
      event,
      unsealedItemTags,
      ownerPubkey: _relayGateway.currentAuthenticatedPubkey(),
    );
    return true;
  }
}
