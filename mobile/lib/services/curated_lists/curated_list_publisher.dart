// ABOUTME: Coordinates durable curated-list publication and privacy recovery.
// ABOUTME: Keeps unconfirmed intents out of retry and retains NIP-09 requests.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/services/curated_list_relay_gateway.dart';
import 'package:openvine/services/curated_lists/curated_list_recovery_journal.dart';
import 'package:unified_logger/unified_logger.dart';

/// Persists a replacement only while [current] is still the captured row.
typedef PersistCuratedList = Future<bool> Function(
  CuratedList current,
  CuratedList replacement,
);

/// Positive authority for the exact target at the point of relay dispatch.
typedef CuratedListPublicationAuthorization = bool Function(CuratedList target);

/// The app's publication adapter; the cache owner supplies its storage edge.
///
/// Privacy and permissions stay at their last accepted values during a send.
/// Only a relay-acknowledged target enters the durable recovery journal.
class CuratedListPublisher {
  CuratedListPublisher({
    required NostrClient client,
    required CuratedListRelayGateway gateway,
    required CuratedListPublishClock publishClock,
    required CuratedList? Function(String) findList,
    required PersistCuratedList persistList,
    required CuratedListRecoveryJournal recoveryJournal,
    required bool Function() isCurrentSession,
    required CuratedListPublicationAuthorization isPublicationAuthorized,
    bool Function(CuratedList target, String eventId)?
    isAcceptedPublicationAuthorized,
    void Function(CuratedList target, Event event)? onPublicationAccepted,
    void Function(CuratedList target, Event event)? onPublicationSuperseded,
    void Function(String eventId)? onRevisionReplaced,
    Future<bool> Function(Event event)? persistSignedDefault,
  }) : _client = client,
       _gateway = gateway,
       _clock = publishClock,
       _findList = findList,
       _persistList = persistList,
       _recovery = recoveryJournal,
       _isCurrentSession = isCurrentSession,
       _isPublicationAuthorized = isPublicationAuthorized,
       _isAcceptedPublicationAuthorized = isAcceptedPublicationAuthorized,
       _onPublicationAccepted = onPublicationAccepted,
       _onPublicationSuperseded = onPublicationSuperseded,
       _onRevisionReplaced = onRevisionReplaced,
       _persistSignedDefault = persistSignedDefault;

  final NostrClient _client;
  final CuratedListRelayGateway _gateway;
  final CuratedListPublishClock _clock;
  final CuratedList? Function(String) _findList;
  final PersistCuratedList _persistList;

  final CuratedListRecoveryJournal _recovery;
  final bool Function() _isCurrentSession;
  final CuratedListPublicationAuthorization _isPublicationAuthorized;
  final bool Function(CuratedList target, String eventId)?
  _isAcceptedPublicationAuthorized;
  final void Function(CuratedList target, Event event)? _onPublicationAccepted;
  final void Function(CuratedList target, Event event)?
  _onPublicationSuperseded;
  final void Function(String eventId)? _onRevisionReplaced;

  final Future<bool> Function(Event event)? _persistSignedDefault;

  bool _isCommittedPublicationAuthorized(CuratedList target, String eventId) =>
      _isAcceptedPublicationAuthorized?.call(target, eventId) ??
      _isPublicationAuthorized(target);

  bool _owns(String owner) =>
      _isCurrentSession() && _gateway.currentAuthenticatedPubkey() == owner;

  /// Signs and sends [source], and returns whether it was sent, or with
  /// [confirmed] whether a relay accepted it.
  ///
  /// The attempt is saved first, so a sync can send it again. With
  /// [saveBeforeSend] false the list is saved only after that success.
  Future<bool> publish(
    CuratedList source, {
    Event? signedRetry,
    bool confirmed = false,
    bool saveBeforeSend = true,
    void Function()? onPublicationUnconfirmed,
    void Function({required bool blocked})? onPublicationRejected,
  }) async {
    var attemptedConfirmedSend = false;
    var relayAccepted = false;
    var reportedUnconfirmed = false;
    void reportUnconfirmed() {
      if (reportedUnconfirmed) return;
      reportedUnconfirmed = true;
      onPublicationUnconfirmed?.call();
    }

    try {
      final target = source.publicationTarget;
      final owner = _gateway.currentAuthenticatedPubkey();
      if (owner == null ||
          target.pubkey != owner ||
          !_owns(owner) ||
          !_isPublicationAuthorized(target) ||
          _recovery.needsRepair(owner)) {
        return false;
      }
      final signingSource = _findList(target.authorScopedId);
      if (signingSource == null) return false;
      final event =
          signedRetry ??
          await _gateway.signList(
            target,
            ownerPubkey: owner,
            createdAt: () => _clock.next(ownerPubkey: owner, listId: target.id),
          );
      if (event == null ||
          event.pubkey != owner ||
          !_owns(owner) ||
          !_isPublicationAuthorized(target)) {
        return false;
      }

      // Preserve owner-signed retry evidence before dispatch. A restart may
      // repeat only this payload, never infer permission from a cached row.
      if (target.id == defaultListId &&
          _persistSignedDefault != null &&
          !await _persistSignedDefault(event)) {
        return false;
      }
      if (!_owns(owner) || !_isPublicationAuthorized(target)) return false;

      var current = _findList(target.authorScopedId);
      if (current == null ||
          current.pubkey != owner ||
          current != signingSource) {
        return false;
      }
      final acknowledged = current.pendingVisibility?.relayAccepted == true
          ? current.pendingVisibility
          : null;
      final signedAt = event.createdAtDateTime;
      final attempt = target
          .stageVisibilityFrom(current)
          .copyWith(
            nostrEventId: current.nostrEventId,
            updatedAt: signedAt.isAfter(current.updatedAt)
                ? signedAt
                : current.updatedAt,
            pendingRepublish: true,
            pendingVisibility: acknowledged,
            clearPendingVisibility: acknowledged == null,
            pendingPlaintextEventIds: current.pendingPlaintextEventIds,
          );
      // Persist the attempted revision, but never a new unconfirmed proposal.
      // If this write fails, the cache callback restores only this candidate.
      final sending = saveBeforeSend ? attempt : current;
      if ((saveBeforeSend && !await _persistList(current, sending)) ||
          !_owns(owner) ||
          !_isPublicationAuthorized(target)) {
        return false;
      }

      final changesPermissions =
          CuratedListVisibility.fromList(current) !=
          CuratedListVisibility.fromList(target);
      final evidenceTicket = changesPermissions
          ? await _recovery.ticket(owner, current.id)
          : null;
      // Ticket capture crosses the shared recovery barrier. A retired lease
      // cannot dispatch, even when that capture produced a ticket before
      // the barrier reported its operation cancelled.
      if (!_owns(owner) ||
          !_isPublicationAuthorized(target) ||
          _recovery.needsRepair(owner) ||
          _findList(target.authorScopedId) != sending) {
        return false;
      }
      if (changesPermissions && evidenceTicket == null) return false;
      final priorPlaintextIds = <String>{
        ...current.pendingPlaintextEventIds,
        if (current.isPublic &&
            !target.isPublic &&
            current.nostrEventId != null)
          current.nostrEventId!,
      };
      if (!_owns(owner) || !_isPublicationAuthorized(target)) return false;
      if (confirmed || changesPermissions) {
        attemptedConfirmedSend = true;
        final outcome = await _client.publishEventAwaitOk(event);
        relayAccepted = outcome.acceptedByAny;
        if (!relayAccepted) {
          Log.warning(
            'List publish not accepted (rejected=${outcome.rejectedBy.length}, '
            'noResponse=${outcome.noResponseFrom.length})',
            name: 'CuratedListPublisher',
            category: LogCategory.system,
          );
          final allRelaysRefused =
              outcome.noResponseFrom.isEmpty &&
              outcome.unreachableTargets.isEmpty &&
              outcome.rejectedBy.isNotEmpty;
          final blocked =
              allRelaysRefused &&
              outcome.rejectedBy.values.every((reason) {
                final normalized = reason.trim().toLowerCase();
                // Only the structured NIP-01 prefix identifies moderation.
                // Arbitrary relay text still fails this send but can be retried.
                return normalized.startsWith('blocked:');
              });
          if (allRelaysRefused) {
            onPublicationRejected?.call(blocked: blocked);
          }
          if (blocked) {
            // Retain the owner's edit, but stop automatic replay even across
            // restarts. The conditional write protects a newer local revision.
            final draft = sending.localEditDraft;
            if (saveBeforeSend && draft != null && _owns(owner)) {
              await _persistList(
                sending,
                sending.copyWith(
                  pendingRepublish: false,
                  hasRelayConflict: true,
                  localEditDraft: CuratedListEditDraft(
                    baseline: draft.baseline,
                    desired: draft.desired,
                    relayBlocked: true,
                  ),
                ),
              );
            }
          } else if (outcome.noResponseFrom.isNotEmpty ||
              outcome.rejectedBy.isEmpty) {
            reportUnconfirmed();
          }
          if (outcome.rejectedBy.values.any(
            (reason) => reason.toLowerCase().contains('future'),
          )) {
            _clock.rejectedFuture(
              ownerPubkey: owner,
              listId: target.id,
              createdAt: event.createdAt,
            );
          }
          // The only remaining proposal can be an earlier acknowledged
          // recovery. A failed new request was never persisted as an intent.
          return false;
        }
      } else {
        final result = await _client.publishEvent(event);
        if (result.failureReason != null) {
          Log.warning(
            'List publish failed (${result.failureReason.runtimeType})',
            name: 'CuratedListPublisher',
            category: LogCategory.system,
          );
          return false;
        }
      }
      var savedAcceptance = true;
      if (changesPermissions) {
        try {
          savedAcceptance = await _recovery.accepted(
            owner: owner,
            listId: current.id,
            visibility: CuratedListVisibility.fromList(
              target,
              relayAccepted: true,
            ),
            eventId: event.id,
            acceptedAt: signedAt,
            plaintextEventIds: priorPlaintextIds,
            ticket: evidenceTicket,
          );
        } catch (error) {
          savedAcceptance = false;
          Log.warning(
            'Acknowledged list recovery storage failed (${error.runtimeType})',
            name: 'CuratedListPublisher',
            category: LogCategory.system,
          );
        }
      }
      // Only minimal captured evidence can outlive the cache's account lease.
      if (!_owns(owner)) return false;
      if (!_isCommittedPublicationAuthorized(target, event.id)) {
        if (relayAccepted) _onPublicationSuperseded?.call(target, event);
        return false;
      }
      current = _findList(target.authorScopedId);
      if (current == null || current.pubkey != owner) return false;
      if (current != sending) {
        // A newer durable relay revision wins; retain only advisory evidence.
        await _recovery.visibilityCommitted(owner, current.id, current);
        // Without a saved attempt, a read during the send can store this very
        // revision before its acceptance is handled here.
        return !saveBeforeSend && current.nostrEventId == event.id;
      }
      final commitsPermissions =
          CuratedListVisibility.fromList(current) !=
          CuratedListVisibility.fromList(target);
      if (commitsPermissions) {
        if (!_owns(owner)) return false;
        if (!_isCommittedPublicationAuthorized(target, event.id)) {
          _onPublicationSuperseded?.call(target, event);
          return false;
        }
        final journal = target
            .stageVisibilityFrom(
              current,
              stageProposal: true,
              relayAccepted: true,
            )
            .copyWith(
              nostrEventId: current.nostrEventId,
              updatedAt: current.updatedAt,
              pendingRepublish: true,
              pendingPlaintextEventIds: current.pendingPlaintextEventIds,
            );
        // Even refused recovery storage projects the retained ACK into this
        // session. Only an explicit Sync may settle it; cleanup must drain it.
        if (!await _persistList(current, journal) || !_owns(owner)) {
          return false;
        }
        if (!_isCommittedPublicationAuthorized(target, event.id)) {
          if (relayAccepted) _onPublicationSuperseded?.call(target, event);
          return false;
        }
        if (!savedAcceptance) {
          return false;
        }
        current = _findList(target.authorScopedId);
        if (current == null || current != journal) return false;
      }

      // Capture old plaintext IDs before replacing the event identity. The
      // outbox is durable in the same commit as the private accepted state.
      final plaintextIds = <String>{...current.pendingPlaintextEventIds};
      if (current.isPublic &&
          !target.isPublic &&
          current.nostrEventId != null) {
        plaintextIds.add(current.nostrEventId!);
      }
      final committed = (saveBeforeSend ? current : attempt).copyWith(
        nostrEventId: event.id,
        updatedAt: signedAt.isAfter(current.updatedAt)
            ? signedAt
            : current.updatedAt,
        isPublic: target.isPublic,
        isCollaborative: target.isCollaborative,
        allowedCollaborators: target.allowedCollaborators,
        pendingRepublish: false,
        clearLocalEditDraft: true,
        hasRelayConflict: false,
        clearPendingVisibility: true,
        pendingPlaintextEventIds: plaintextIds.toList(growable: false),
      );
      if (!_isCommittedPublicationAuthorized(target, event.id)) {
        if (relayAccepted) _onPublicationSuperseded?.call(target, event);
        return false;
      }
      if (!await _persistList(current, committed) || !_owns(owner)) {
        return false;
      }
      if (!_isCommittedPublicationAuthorized(target, event.id)) {
        if (relayAccepted) _onPublicationSuperseded?.call(target, event);
        return false;
      }
      if (!await _recovery.visibilityCommitted(
            owner,
            committed.id,
            committed,
          ) ||
          !_owns(owner) ||
          !_isCommittedPublicationAuthorized(target, event.id)) {
        return false;
      }
      // Failure of advisory redaction does not undo an accepted replacement.
      // Its IDs remain stored for a later sync, without claiming erasure.
      // The sent revision is now the one held here, so a relay still serving
      // the revisions it replaced is behind.
      for (final id in {
        current.nostrEventId,
        current.localEditDraft?.baseline.nostrEventId,
      }) {
        if (id != null && id != event.id) _onRevisionReplaced?.call(id);
      }
      if (relayAccepted) _onPublicationAccepted?.call(target, event);
      await retryPlaintextRedactions(target.authorScopedId);
      return true;
    } catch (error) {
      if (attemptedConfirmedSend && !relayAccepted) reportUnconfirmed();
      Log.warning(
        'Curated list publication deferred (${error.runtimeType})',
        name: 'CuratedListPublisher',
        category: LogCategory.system,
      );
      return false;
    }
  }

  /// Retries event-specific requests without republishing an accepted list.
  ///
  /// The owner journal also covers a row wiped by ordinary logout. A pending
  /// permission transition needs an owned row recovered first; an accepted
  /// private commit's deletion IDs can be delivered without its payload.
  Future<bool> retryPlaintextRedactions(String authorScopedId) async {
    final separator = authorScopedId.indexOf(':');
    if (separator < 1) return false;
    final owner = authorScopedId.substring(0, separator);
    final listId = authorScopedId.substring(separator + 1);
    if (!_owns(owner) || _recovery.needsRepair(owner)) return false;
    var current = _findList(authorScopedId);
    var saved = _recovery.record(owner, listId);
    if (current?.hasPendingPermissionRecovery == true) return false;
    if (saved?.requiresPrivateCommit == true && current?.isPublic == true) {
      return false;
    }
    if (saved?.visibility != null || saved?.requiresPrivateCommit == true) {
      if (current == null ||
          current.nostrEventId == null ||
          current.pendingRepublish ||
          _recovery.needsPermissionRecovery(current, owner)) {
        return false;
      }
      if (!await _recovery.visibilityCommitted(owner, listId, current) ||
          !_owns(owner)) {
        return false;
      }
      saved = _recovery.record(owner, listId);
    }
    if (saved?.acceptedAt != null) {
      _clock.observeRevision(
        ownerPubkey: owner,
        listId: listId,
        updatedAt: saved!.acceptedAt!,
      );
    }
    final pending = <String>{
      ...?current?.pendingPlaintextEventIds,
      ...?saved?.plaintextEventIds,
    };
    for (final eventId in pending) {
      try {
        current = _findList(authorScopedId);
        if (!_owns(owner) || current?.hasPendingPermissionRecovery == true) {
          return false;
        }
        final createdAt = _clock.next(ownerPubkey: owner, listId: listId);
        if (current != null) {
          final reservedAt = DateTime.fromMillisecondsSinceEpoch(
            createdAt * 1000,
          );
          final reserved = current.copyWith(
            updatedAt: reservedAt.isAfter(current.updatedAt)
                ? reservedAt
                : current.updatedAt,
          );
          if (!await _persistList(current, reserved) || !_owns(owner)) {
            return false;
          }
        }
        final accepted = await _gateway.redactPlaintextListEvent(
          eventId,
          ownerPubkey: owner,
          createdAt: createdAt,
        );
        if (!accepted || !_owns(owner)) {
          Log.warning(
            'Plaintext deletion request not accepted; recovery retained',
            name: 'CuratedListPublisher',
            category: LogCategory.system,
          );
          return false;
        }
        current = _findList(authorScopedId);
        if (current != null) {
          final completed = current.copyWith(
            pendingPlaintextEventIds: current.pendingPlaintextEventIds
                .where((id) => id != eventId)
                .toList(growable: false),
          );
          if (!await _persistList(current, completed) || !_owns(owner)) {
            return false;
          }
        }
        if (!await _recovery.redactionAccepted(owner, listId, eventId) ||
            !_owns(owner)) {
          return false;
        }
      } catch (error) {
        Log.warning(
          'Plaintext redaction deferred (${error.runtimeType})',
          name: 'CuratedListPublisher',
          category: LogCategory.system,
        );
        return false;
      }
    }
    return true;
  }
}
