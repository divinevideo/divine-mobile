// ABOUTME: Replays explicit local edits against a fresh curated-list revision.
// ABOUTME: Preserves remote members and retains ambiguous edits as conflicts.

import 'package:collection/collection.dart';
import 'package:models/models.dart';

/// Pure three-way reconciliation; null means the owner must resolve a conflict.
abstract final class CuratedListDraftReconciler {
  static const _equal = DeepCollectionEquality();

  /// Payload fields edited by list APIs, excluding delivery and cache metadata.
  static const _fields = [
    'name',
    'description',
    'imageUrl',
    'videoEventIds',
    'isPublic',
    'tags',
    'isCollaborative',
    'allowedCollaborators',
    'thumbnailEventId',
    'playOrder',
  ];

  // These fields came from decoded models. Only old cache rows need the
  // legacy content heuristic, even if the edit changed visibility.
  static CuratedList _fromFields(Map<String, dynamic> fields) =>
      CuratedList.fromJson(
        fields
          ..remove('localEditDraft')
          ..['explicitDescription'] = true,
      );

  /// Extends existing intent with only changes made by the latest operation.
  static CuratedListEditDraft stage(CuratedList previous, CuratedList updated) {
    final draft = previous.localEditDraft;
    final value = (draft?.desired ?? previous).toJson()
      ..['pubkey'] = updated.pubkey;
    final before = previous.toJson();
    final after = updated.toJson();
    for (final field in _fields) {
      if (!_equal.equals(before[field], after[field])) {
        value[field] = after[field];
      }
    }
    if (previous.unresolvedDescription != updated.unresolvedDescription) {
      value.remove('unresolvedDescription');
    }
    final desired = _fromFields(value);
    return CuratedListEditDraft(
      baseline: draft?.baseline ?? previous.copyWith(pubkey: updated.pubkey),
      // The playback tag is the one preserved tag the app edits.
      desired: previous.playsContinuously == updated.playsContinuously
          ? desired
          : desired.withContinuousPlayback(
              continuous: updated.playsContinuously,
            ),
      canReplay: draft?.canReplay ?? true,
    );
  }

  static bool _isPublicSeries(CuratedList list) =>
      list.isSeries && list.isPublic;

  /// Old rows copied the tag or, absent a tag, the signed content. A
  /// different value on a pending row was entered locally.
  static String? resolvePendingDescription(
    String unresolved,
    CuratedList remote,
    String signedContent,
  ) => unresolved == (remote.description ?? signedContent)
      ? remote.description
      : unresolved;

  /// Returns the fresh revision plus only proven local deltas.
  static CuratedList? reconcile(
    CuratedListEditDraft draft,
    CuratedList remote, {
    String? signedContent,
  }) {
    if (!draft.canReplay) return null;
    final baseline = draft.baseline;
    final desired = draft.desired;
    if (baseline.authorScopedId != remote.authorScopedId ||
        desired.authorScopedId != remote.authorScopedId) {
      return null;
    }
    // A private draft never inherits a visibility expansion from another copy.
    if (!desired.isPublic && remote.isPublic && !baseline.isPublic) return null;
    // Membership edits staged on an ordinary list need a new decision when
    // the authoritative revision is a series.
    if (!baseline.isSeries &&
        remote.isSeries &&
        !_equal.equals(baseline.videoEventIds, desired.videoEventIds)) {
      return null;
    }
    // An episode addition depends on the list still being a public series.
    // A queued removal or reorder can apply to either kind of list.
    if (_isPublicSeries(baseline) &&
        _isPublicSeries(desired) &&
        !_isPublicSeries(remote)) {
      final baselineReferences = baseline.videoEventIds.toSet();
      if (desired.seriesEpisodes.any(
        (episode) => !baselineReferences.contains(episode),
      )) {
        return null;
      }
    }
    // A draft staged on a pending pre-draft row already contains local
    // edits on both sides. Only its exact signed revision can supply the
    // original fields. Never infer a permission change from this snapshot.
    final pendingBaseline =
        baseline.pendingRepublish && baseline.nostrEventId != null;
    final after = desired.toJson();
    if (pendingBaseline) {
      if (baseline.nostrEventId != remote.nostrEventId ||
          CuratedListVisibility.fromList(baseline) !=
              CuratedListVisibility.fromList(remote)) {
        return null;
      }
      final unresolved = desired.unresolvedDescription;
      if (unresolved != null) {
        final content = remote.description ?? signedContent;
        if (content == null) return null;
        after['description'] = resolvePendingDescription(
          unresolved,
          remote,
          content,
        );
      }
    }
    final before = (pendingBaseline ? remote : baseline).toJson();
    // An explicit clear of hidden cache text looks like null on both sides.
    // Compare against the original text so a later remote edit still conflicts.
    if (!pendingBaseline &&
        baseline.unresolvedDescription != null &&
        desired.unresolvedDescription == null &&
        desired.description == null) {
      before['description'] = baseline.unresolvedDescription;
    }
    // Older drafts stored both signed tags and generated content as text.
    // Only the identical signed revision can disambiguate that baseline
    // without hiding an intervening remote clear.
    if (baseline.isPublic &&
        baseline.nostrEventId != null &&
        baseline.nostrEventId == remote.nostrEventId &&
        baseline.description != desired.description &&
        CuratedList.legacyPublicDescription(remote.description) == null &&
        CuratedList.legacyPublicDescription(baseline.description) == null) {
      before['description'] = remote.description;
    }
    final result = remote.toJson();
    final localPermissionsChanged =
        CuratedListVisibility.fromList(baseline) !=
        CuratedListVisibility.fromList(desired);
    // Privacy flips change the meaning of every member and collaborator. Never
    // infer consent to publish or revoke a concurrently changed permission set.
    if (localPermissionsChanged &&
        (remote.isPublic != baseline.isPublic ||
            (desired.isPublic != baseline.isPublic &&
                CuratedListVisibility.fromList(remote) !=
                    CuratedListVisibility.fromList(baseline))) &&
        CuratedListVisibility.fromList(remote) !=
            CuratedListVisibility.fromList(desired)) {
      return null;
    }

    for (final field in _fields) {
      if (_equal.equals(before[field], after[field])) continue;
      if (field == 'videoEventIds' ||
          field == 'allowedCollaborators' ||
          field == 'tags') {
        final oldValues = List<String>.from(before[field] as List);
        final wanted = List<String>.from(after[field] as List);
        final fresh = List<String>.from(result[field] as List);
        final merged = <String>{...fresh}
          ..removeAll(oldValues.where((value) => !wanted.contains(value)))
          ..addAll(wanted.where((value) => !oldValues.contains(value)));
        if (field == 'videoEventIds') {
          final shared = oldValues.where(wanted.contains).toSet();
          final oldOrder = oldValues.where(shared.contains).toList();
          final localOrder = wanted.where(shared.contains).toList();
          final liveShared = shared.intersection(fresh.toSet());
          final remoteOrder = fresh.where(liveShared.contains).toList();
          final originalRemoteOrder = oldValues
              .where(liveShared.contains)
              .toList();
          final desiredRemoteOrder = wanted.where(liveShared.contains).toList();
          final insertionOrder = [
            ...oldValues.where(wanted.contains),
            ...wanted.where((value) => !oldValues.contains(value)),
          ];
          final reordered =
              !_equal.equals(oldOrder, localOrder) ||
              !_equal.equals(wanted, insertionOrder);
          if (reordered &&
              !_equal.equals(remoteOrder, originalRemoteOrder) &&
              !_equal.equals(remoteOrder, desiredRemoteOrder)) {
            return null;
          }
          result[field] = reordered
              ? [
                  ...wanted.where(merged.contains),
                  ...fresh.where(
                    (value) =>
                        merged.contains(value) && !wanted.contains(value),
                  ),
                ]
              : merged.toList();
        } else {
          result[field] = merged.toList();
        }
      } else {
        if (!_equal.equals(result[field], before[field]) &&
            !_equal.equals(result[field], after[field])) {
          return null;
        }
        result[field] = after[field];
      }
    }
    if (!_equal.equals(
          before['allowedCollaborators'],
          after['allowedCollaborators'],
        ) &&
        desired.isCollaborative == desired.allowedCollaborators.isNotEmpty &&
        result['isPublic'] == true) {
      result['isCollaborative'] =
          (result['allowedCollaborators'] as List).isNotEmpty;
    }
    if (result['isPublic'] == false && result['isCollaborative'] == true) {
      return null;
    }
    // Another copy may have taken the chosen cover's episode out or made the
    // series private while this draft waited, or the reverse.
    final merged = _fromFields(result).withoutLapsedCover();
    // A boolean edit cannot conflict: the remote holds either side of it.
    final reconciled = baseline.playsContinuously == desired.playsContinuously
        ? merged
        : merged.withContinuousPlayback(continuous: desired.playsContinuously);
    return reconciled.copyWith(
      pendingRepublish: true,
      localEditDraft: CuratedListEditDraft(
        baseline: remote,
        desired: reconciled,
      ),
    );
  }
}
