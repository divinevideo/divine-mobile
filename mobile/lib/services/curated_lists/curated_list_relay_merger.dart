// ABOUTME: Reconciles decoded relay lists with the device's curated-list cache.
// ABOUTME: Preserves unpublished items, privacy constraints and deletion records.

import 'dart:convert';

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/services/curated_list_relay_gateway.dart';
import 'package:openvine/services/curated_lists/prefs_curated_list_store.dart';
import 'package:unified_logger/unified_logger.dart';

/// Applies relay revisions synchronously after the caller checks its session.
/// Persistence and asynchronous relay work remain the caller's responsibility.
class CuratedListRelayMerger {
  const CuratedListRelayMerger({
    required this.lists,
    required this.store,
    required this.subscribedListIds,
    required this.isSubscribedToList,
    required this.defaultListId,
    this.onParsedList,
    this.now = DateTime.now,
  });

  final List<CuratedList> lists;
  final PrefsCuratedListStore store;
  final Set<String> subscribedListIds;
  final bool Function(String) isSubscribedToList;
  final String defaultListId;
  final void Function(CuratedList)? onParsedList;
  final DateTime Function() now;

  /// Unsent edits and redactions do not establish a relay revision timestamp.
  /// Keep differing signed copies until their original delta can be recovered.
  static bool hasConflictingPendingRevision(
    CuratedList local,
    CuratedList incoming, {
    required bool publicationInFlight,
  }) {
    final localSecond = local.updatedAt.millisecondsSinceEpoch ~/ 1000;
    final incomingSecond = incoming.updatedAt.millisecondsSinceEpoch ~/ 1000;
    return local.nostrEventId != incoming.nostrEventId &&
        // An unresolved description cannot have been sent, even while
        // publication is in flight for this list.
        ((local.pendingRepublish &&
                (!publicationInFlight ||
                    local.unresolvedDescription != null)) ||
            (local.nostrEventId != null &&
                (localSecond > incomingSecond ||
                    (local.pendingRepublish &&
                        localSecond == incomingSecond)))) &&
        !samePublicationValue(local, incoming);
  }

  /// Whether [incoming] is an earlier state of the last revision this device
  /// confirmed for [local], so the relay is answering from behind rather than
  /// reporting an edit made elsewhere.
  ///
  /// Merging such a revision would treat the videos it lacks as removed, and
  /// judging it a conflict blocks the list until the relay catches up. Being
  /// older is not enough: a device clock running ahead can make an unseen
  /// edit look older, so the revision must also hold nothing the confirmed one
  /// lacks. Only a confirmed revision has a known time: an unsent row's
  /// [CuratedList.updatedAt] is its edit time, so those rows are not judged.
  static bool isStaleRevision(CuratedList local, CuratedList incoming) {
    final confirmed = local.localEditDraft?.baseline ?? local;
    final confirmedSecond = confirmed.updatedAt.millisecondsSinceEpoch ~/ 1000;
    final incomingSecond = incoming.updatedAt.millisecondsSinceEpoch ~/ 1000;
    if (confirmed.nostrEventId == null ||
        confirmed.pendingRepublish ||
        incoming.nostrEventId == confirmed.nostrEventId ||
        incomingSecond >= confirmedSecond) {
      return false;
    }
    final held = confirmed.videoEventIds.toSet();
    return incoming.videoEventIds.every(held.contains) &&
        samePublicationValue(
          confirmed.copyWith(videoEventIds: incoming.videoEventIds),
          incoming,
        );
  }

  /// Applies an editor's membership delta to the freshly reconciled permissions.
  static List<String> mergeCollaboratorEdit({
    required List<String> current,
    required List<String> baseline,
    required List<String> desired,
  }) =>
      (<String>{...current}
            ..addAll(desired.where((key) => !baseline.contains(key)))
            ..removeAll(baseline.where((key) => !desired.contains(key))))
          .toList();

  /// Compare the intended payload, independently of local/retry timestamps.
  /// A relay echo can confirm an earlier send whose acknowledgement was lost.
  static bool samePublicationValue(CuratedList left, CuratedList right) {
    // Hidden legacy text is absent from the outgoing tags. A different
    // revision with no description cannot acknowledge that pending edit.
    if (left.nostrEventId != right.nostrEventId &&
        ((left.pendingRepublish && left.unresolvedDescription != null) ||
            (right.pendingRepublish && right.unresolvedDescription != null))) {
      return false;
    }
    String value(CuratedList list) {
      final target = list.publicationTarget;
      return jsonEncode([
        target.isPublic,
        CuratedListConverter.toEventTags(target),
      ]);
    }

    return value(left) == value(right);
  }

  /// A failed unseal never replaces a cached list with an empty public copy.
  void merge(
    Event event,
    UnsealedItemTags unsealedItemTags, {
    required String? ownerPubkey,
  }) {
    if (unsealedItemTags.status == UnsealItemTagsStatus.failed) {
      Log.warning(
        'Skipping list event ${event.id} because its private items '
        'could not be unsealed',
        name: 'CuratedListService',
        category: LogCategory.system,
      );
      return;
    }

    final curatedList = CuratedListConverter.fromEvent(
      event,
      privateTags: unsealedItemTags.tags,
      isPrivateEvent: unsealedItemTags.status == UnsealItemTagsStatus.unsealed,
    );
    if (curatedList == null) {
      Log.warning(
        'Failed to parse list event: ${event.id}',
        name: 'CuratedListService',
        category: LogCategory.system,
      );
      return;
    }
    onParsedList?.call(curatedList);
    final dTag = curatedList.id;
    if (dTag == defaultListId && store.wasDefaultListDeleted()) {
      Log.debug(
        'Skipping deleted default list event from relay: ${event.id}',
        name: 'CuratedListService',
        category: LogCategory.system,
      );
      return;
    }

    // Check if we already have this list locally
    final existingListIndex = lists.indexWhere(
      (list) =>
          list.id == dTag &&
          (list.pubkey == event.pubkey ||
              (list.pubkey == null &&
                  event.pubkey == ownerPubkey &&
                  !isSubscribedToList(list.id))),
    );

    if (existingListIndex != -1) {
      final existingList = lists[existingListIndex];
      if (existingList.nostrEventId == event.id) {
        // A row cached by an older app may lack the tags that this same
        // signed revision carries. Recover them without replacing local state.
        // A pending row from before drafts only needs resolution if it
        // still has ambiguous text. A pending clear must stay cleared.
        final unresolved = existingList.unresolvedDescription;
        final recoverDescription =
            existingList.isPublic &&
            curatedList.isPublic &&
            // A pending deletion of an earlier public event does not
            // change the description on the current signed revision.
            !existingList.hasRelayConflict &&
            existingList.localEditDraft == null &&
            !existingList.hasPendingPermissionRecovery &&
            existingList.pendingVisibility == null &&
            existingList.description == null &&
            (existingList.pendingRepublish
                ? unresolved != null
                : CuratedList.legacyPublicDescription(
                        curatedList.description,
                      ) ==
                      null);
        // Older builds cached the description tag or, without one, content.
        // Text differing from that exact revision was edited locally.
        final description =
            recoverDescription &&
                existingList.pendingRepublish &&
                unresolved != null
            ? CuratedListDraftReconciler.resolvePendingDescription(
                unresolved,
                curatedList,
                CuratedListConverter.legacyPublicDescriptionSource(event),
              )
            : curatedList.description;
        lists[existingListIndex] = existingList.copyWith(
          description: recoverDescription ? description : null,
          clearDescription: recoverDescription && description == null,
          preservedTags: curatedList.preservedTags,
          preservedPrivateTags: curatedList.preservedPrivateTags,
        );
        return;
      }
      final isSameOwner =
          existingList.pubkey == event.pubkey ||
          (existingList.pubkey == null &&
              event.pubkey == ownerPubkey &&
              !subscribedListIds.contains(existingList.id));
      if (existingList.nostrEventId == null &&
          !existingList.pendingRepublish &&
          isSameOwner) {
        final merged = CuratedListConverter.mergeUnpublished(
          existingList,
          curatedList,
          mergedAt: now(),
        );
        if ((existingList.isCollaborative || curatedList.isCollaborative) &&
            !merged.isCollaborative) {
          Log.warning(
            'Keeping list $dTag private and dropping collaboration during relay merge',
            name: 'CuratedListService',
            category: LogCategory.system,
          );
        }
        lists[existingListIndex] = merged;
        Log.info(
          'Merged unpublished local and relay copies of list $dTag',
          name: 'CuratedListService',
          category: LogCategory.system,
        );
        return;
      }

      final existingSecond =
          existingList.updatedAt.millisecondsSinceEpoch ~/ 1000;
      if (event.createdAt > existingSecond ||
          (event.createdAt == existingSecond &&
              !existingList.pendingRepublish &&
              existingList.nostrEventId != null &&
              event.id.compareTo(existingList.nostrEventId!) < 0)) {
        Log.debug(
          'Updating existing list from relay: ${curatedList.name}',
          name: 'CuratedListService',
          category: LogCategory.system,
        );

        final plaintextIds = <String>{
          ...existingList.pendingPlaintextEventIds,
          if (existingList.isPublic &&
              !curatedList.isPublic &&
              existingList.nostrEventId != null)
            existingList.nostrEventId!,
        };
        lists[existingListIndex] = curatedList.copyWith(
          createdAt: existingList.createdAt,
          pendingPlaintextEventIds: plaintextIds.toList(growable: false),
        );
      } else {
        Log.debug(
          'Skipping older relay version of list: ${curatedList.name}',
          name: 'CuratedListService',
          category: LogCategory.system,
        );
      }
    } else {
      // Checked here rather than earlier so the tombstone only ever blocks a
      // resurrection. A list still present locally keeps syncing normally,
      // which is what should happen if a delete failed after recording it.
      if (store.wasListDeleted(event.pubkey, dTag)) {
        Log.debug(
          'Skipping deleted list event from relay: $dTag',
          name: 'CuratedListService',
          category: LogCategory.system,
        );
        return;
      }

      // Add new list from relay
      Log.debug(
        'Adding new list from relay: ${curatedList.name}',
        name: 'CuratedListService',
        category: LogCategory.system,
      );

      lists.add(curatedList);
    }
  }
}
