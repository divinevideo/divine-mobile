// ABOUTME: The until cursor Nostr.readAllEvents walks back through relay
// ABOUTME: history with: what one page means for the next.

import 'query_relay_summary.dart';

/// What [nextPagedReadStep] tells a paged read to do after a page.
sealed class PagedReadStep {
  const PagedReadStep();
}

/// Read another page, at `until: until`.
final class ReadPageAt extends PagedReadStep {
  const ReadPageAt(this.until);

  final int until;
}

/// End the walk. [isComplete] says whether it has read everything.
final class EndPagedRead extends PagedReadStep {
  const EndPagedRead({
    required this.isComplete,
    this.saturatedAt,
    this.authorizationGapOnly = false,
  });

  final bool isComplete;

  /// Positive traversal reached its end, but authorization still withholds
  /// unknown events. This never certifies absence or exhaustive history.
  final bool authorizationGapOnly;

  /// The cursor second a capped relay could not page through.
  /// Other incomplete exits carry no saturation evidence.
  final int? saturatedAt;
}

/// Where a paged read goes after a page read at `until: cursor`, null when
/// the walk started without one.
///
/// [relays] are the relays that sent the page an event, cache relays aside,
/// as the relay pool counted them, and [previousRelays] the same for the
/// page before it. None sent anything newer than [cursor], since the pool
/// drops what the filter does not match. A relay sends its newest events
/// first, so each one has sent everything it holds after its oldest event.
/// [sentTo] names the relays that took the page's REQ and [firstSentTo] the
/// relays that took the first page's, and [since] is the filter's `since`, if
/// any. [settled], [confirmedExhaustive] and [possiblyCapped] are the page's
/// `QueryResult.isComplete`, `confirmedExhaustive` and `possiblyCapped`, and
/// [cappedWithoutEvents] is `QueryOutcome.cappedWithoutEvents`.
///
/// * A page that did not settle ends the walk incomplete.
/// * So does any authorization-restricted page: withheld events may be newer
///   than its oldest returned event, outside every subsequent older page.
/// * So does a page whose REQ a relay in [previousRelays] did not take: the
///   walk was following that relay, and asked it nothing below the cursor.
/// * So does a page whose REQ a relay took that missed the first page's: the
///   walk has asked that relay for nothing above this page's cursor, so its
///   newer events were never read.
/// * So does a page a relay in [cappedWithoutEvents] may have been capped on:
///   it sent the page no event to page by, so no later page's `until` is
///   known to be below what it withheld.
/// * Otherwise a page every relay confirmed exhaustive ends the walk
///   complete.
/// * A capped relay whose oldest event is in the cursor's second ends the walk
///   incomplete: it may hold more events in that second than any `until` can
///   reach.
/// * Otherwise the next page starts at the latest of the relays' oldest
///   `created_at`, inclusive, so a second the page split is asked for again.
///   An uncapped relay whose oldest event is in the cursor's second counts
///   one second below it: it may still hold more below that second without
///   saying so, and one second back is as far as the cursor can move
///   without passing it.
/// * With no relay to go by, or with the next page below [since], where
///   nothing can match, the walk ends, complete unless a relay may be
///   capped.
/// [requireBoundaryEvidence] opts a safety-sensitive caller into rejecting a
/// nonempty stalled second without per-relay positive boundary evidence. Earlier
/// page sizes do not prove a later request's effective capacity is unchanged.
/// [continueAfterAuth] allows positive-event collectors to walk older pages
/// despite authorization gaps. All cursor/cohort checks still apply; terminal
/// authorization gaps return incomplete with [EndPagedRead.authorizationGapOnly].
/// [authRestrictedRelays] includes empty restricted answers without summaries.
PagedReadStep nextPagedReadStep({
  required int? cursor,
  required int? since,
  required List<QueryRelaySummary> relays,
  required List<QueryRelaySummary> previousRelays,
  required List<String> sentTo,
  required List<String> firstSentTo,
  required bool settled,
  required bool confirmedExhaustive,
  required bool possiblyCapped,
  required List<String> cappedWithoutEvents,
  bool requireBoundaryEvidence = false,
  bool continueAfterAuth = false,
  List<String> authRestrictedRelays = const [],
}) {
  if (!settled) return const EndPagedRead(isComplete: false);
  final restricted = {
    ...authRestrictedRelays,
    for (final relay in relays)
      if (relay.authRestricted) relay.url,
  };
  if (!continueAfterAuth && restricted.isNotEmpty) {
    return const EndPagedRead(isComplete: false);
  }
  if (previousRelays.any((relay) => !sentTo.contains(relay.url))) {
    return const EndPagedRead(isComplete: false);
  }
  if (sentTo.any((url) => !firstSentTo.contains(url))) {
    return const EndPagedRead(isComplete: false);
  }
  if (cappedWithoutEvents.any(
    (url) => !continueAfterAuth || !restricted.contains(url),
  )) {
    return const EndPagedRead(isComplete: false);
  }
  if (confirmedExhaustive) {
    return EndPagedRead(
      isComplete: restricted.isEmpty,
      authorizationGapOnly: restricted.isNotEmpty,
    );
  }
  // A relay answering above until did not honour the cursor. It supplies
  // no evidence of a same-second bucket the caller can safely step past.
  if (cursor != null &&
      relays.any((relay) => relay.capped && relay.oldestCreatedAt > cursor)) {
    return const EndPagedRead(isComplete: false);
  }
  int? next;
  for (final relay in relays) {
    var reach = relay.oldestCreatedAt;
    if (cursor != null && reach >= cursor) {
      if (relay.capped ||
          (requireBoundaryEvidence && !relay.boundaryComplete)) {
        return EndPagedRead(isComplete: false, saturatedAt: cursor);
      }
      reach = cursor - 1;
    }
    if (next == null || reach > next) next = reach;
  }
  if (next == null || (since != null && next < since)) {
    return EndPagedRead(
      isComplete: !possiblyCapped && restricted.isEmpty,
      authorizationGapOnly: restricted.isNotEmpty,
    );
  }
  return ReadPageAt(next);
}
