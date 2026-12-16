// ABOUTME: Orders two copies of the same curated list by relay revision.
// ABOUTME: An unsent local edit counts as the revision it was made on.

import 'package:models/models.dart';

/// Whether [list] is a newer revision of the same list than [other].
///
/// Nostr dates revisions in seconds and breaks a tie with the lowest event id.
bool isNewerListRevision(CuratedList list, CuratedList other) {
  final time = list.updatedAt.millisecondsSinceEpoch ~/ 1000;
  final otherTime = other.updatedAt.millisecondsSinceEpoch ~/ 1000;
  if (time != otherTime) return time > otherTime;
  final id = list.nostrEventId;
  final otherId = other.nostrEventId;
  return id != null && otherId != null && id.compareTo(otherId) < 0;
}

/// The relay revision [list] rests on. An unsent edit is dated when it was
/// made, so comparing the edited copy itself would put it after every
/// revision published before the edit.
CuratedList relayRevisionOf(CuratedList list) =>
    list.localEditDraft?.baseline ?? list;
