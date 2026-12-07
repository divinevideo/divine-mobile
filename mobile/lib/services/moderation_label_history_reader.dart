// ABOUTME: Bounded label history with explicit network completeness evidence.
// ABOUTME: Retains partial warnings while keeping known gaps ineligible for previews.
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:openvine/constants/nostr_event_kinds.dart';
import 'package:unified_logger/unified_logger.dart';

enum LabelerHistoryStop { complete, incomplete, cancelled }

typedef LabelerHistoryResult = ({
  List<Event> events,
  bool completeForPreview,
  bool timedOut,
  bool noRelays,
  LabelerHistoryStop stop,
});

class ModerationLabelHistoryReader {
  const ModerationLabelHistoryReader({
    required this.readPage,
    required int pageSize,
    required int maxPages,
    required Duration budget,
  }) : _labelerHistoryPageSize = pageSize,
       _maxLabelerHistoryPages = maxPages,
       _labelerHistoryBudget = budget;
  final Future<QueryResult> Function(List<Filter>) readPage;
  final int _labelerHistoryPageSize;
  final int _maxLabelerHistoryPages;
  final Duration _labelerHistoryBudget;
  Future<LabelerHistoryResult> read(
    String pubkey, {
    required bool Function() isCurrent,
  }) async {
    final collected = <Event>[];
    final seenIds = <String>{};
    int? until;
    var pages = 0;
    var completeForPreview = true;
    final elapsed = Stopwatch()..start();

    while (true) {
      // dispose() and _unloadLabeler() cannot cancel a page already awaited,
      // so re-check between pages rather than keep querying the shared client
      // on behalf of a labeler nothing wants any more.
      if (!isCurrent()) {
        return (
          events: collected,
          completeForPreview: completeForPreview,
          timedOut: false,
          noRelays: false,
          stop: LabelerHistoryStop.cancelled,
        );
      }

      // Checked only once a page has been attempted, so the budget bounds how
      // long the walk may keep the shared query path rather than whether it
      // runs at all.
      if (pages > 0 && elapsed.elapsed >= _labelerHistoryBudget) {
        Log.warning(
          'Labeler history paging spent its $_labelerHistoryBudget budget '
          'after $pages page(s) for ${pubkeyForLogs(pubkey)}; applying '
          '${collected.length} event(s) and leaving it unloaded so a later '
          'attempt retries',
          name: 'ModerationLabelService',
          category: LogCategory.system,
        );
        return (
          events: collected,
          completeForPreview: completeForPreview,
          timedOut: false,
          noRelays: false,
          stop: LabelerHistoryStop.incomplete,
        );
      }

      // Defensive stop: the loop below always terminates for a relay that
      // reports the end of a labeler's history, so reaching this cap means the
      // relay never does (see the configured page ceiling). Stop, apply
      // what we have, and report incomplete — latching here would make the
      // omitted history permanent for the rest of the session.
      if (pages++ >= _maxLabelerHistoryPages) {
        Log.warning(
          'Labeler history paging hit the $_maxLabelerHistoryPages-page cap '
          'for ${pubkeyForLogs(pubkey)}; applying ${collected.length} '
          'event(s) and leaving it unloaded so a later attempt retries',
          name: 'ModerationLabelService',
          category: LogCategory.system,
        );
        return (
          events: collected,
          completeForPreview: completeForPreview,
          timedOut: false,
          noRelays: false,
          stop: LabelerHistoryStop.incomplete,
        );
      }

      // Keep the network outcome and cap evidence: EOSE is not an exhaustive
      // answer when a relay stopped at a smaller advertised result limit.
      final result = await readPage([
        Filter(
          authors: [pubkey],
          kinds: [NostrEventKinds.label],
          limit: _labelerHistoryPageSize,
          until: until,
        ),
      ]);

      final page = result.events;
      final incomplete =
          !result.isComplete ||
          result.unsentNetworkRelayCount > 0 ||
          result.unansweredRelayCount > 0 ||
          result.answeredNetworkRelayCount == 0;
      // An incomplete page cannot promise there is more history; treat it as
      // terminal (below) rather than a full page to page past.
      // A full page is never proof of the end: the client trims merged relay
      // and cache rows to the filter limit while keeping the relays' own
      // exhaustive flag.
      final morePossible =
          !incomplete &&
          (page.length >= _labelerHistoryPageSize ||
              (!result.confirmedExhaustive && result.possiblyCapped));

      // Collect this page's events — even an incomplete one, whose events carry
      // cached rows still worth applying (matching the pre-paging behaviour of
      // applying `result.events` regardless of `timedOut` / `noRelays`). The
      // single-page common case never inspects event ids: dedup only matters
      // once a second page can re-return the inclusive `until` boundary event.
      var newThisPage = 0;
      for (final event in page) {
        if (seenIds.isEmpty && !morePossible) {
          collected.add(event);
          continue;
        }
        if (seenIds.add(event.id)) {
          collected.add(event);
          newThisPage++;
        }
      }

      // A page nobody fully answered ends the walk. Hand back what we have so
      // the caller applies it (cached rows are still worth showing) and retries.
      if (incomplete) {
        return (
          events: collected,
          completeForPreview: completeForPreview,
          timedOut: result.endedBy != QueryEnd.noRelay,
          noRelays: result.endedBy == QueryEnd.noRelay,
          stop: LabelerHistoryStop.incomplete,
        );
      }
      if (morePossible && page.isEmpty) {
        return (
          events: collected,
          completeForPreview: false,
          timedOut: false,
          noRelays: false,
          stop: LabelerHistoryStop.incomplete,
        );
      }
      // A short page means the relay has no older labels — history is complete.
      if (!morePossible) break;

      // `until` is inclusive, so the oldest event reappears on the next page and
      // is dropped by `seenIds`. Paging past the boundary this way is lossless
      // across created_at ties, where an `oldest - 1` cursor would skip events
      // that share the boundary second.
      final oldest = page.fold<int>(
        page.first.createdAt,
        (lowest, event) => event.createdAt < lowest ? event.createdAt : lowest,
      );

      if (newThisPage == 0) {
        // Nothing new came back and the cursor is stuck. If the whole page sits
        // on a single second equal to the cursor, that second alone holds a
        // full page of labels — step one second past it to reach any older
        // history, since a NIP filter has no sub-second cursor to page within
        // it. Only the un-pageable remainder at that exact second (labels beyond
        // a page sharing one created_at) is dropped. Any other empty result
        // means the relay is ignoring `until` (the page carries events newer
        // than the cursor), so stop rather than spin.
        if (until != null && page.every((event) => event.createdAt == until)) {
          // Losing labels is a moderation-safety event, so say so rather than
          // let it be invisible in a bug report.
          Log.warning(
            'Labeler ${pubkeyForLogs(pubkey)} has a full page of labels at '
            'created_at $until; a NIP filter has no sub-second cursor, so '
            'paging past that second drops any label beyond the first '
            '$_labelerHistoryPageSize sharing it',
            name: 'ModerationLabelService',
            category: LogCategory.system,
          );
          completeForPreview = false;
          until = until - 1;
          continue;
        }
        Log.warning(
          'Labeler history paging stopped because a relay ignored the until '
          'cursor for ${pubkeyForLogs(pubkey)}; applying '
          '${collected.length} event(s) and leaving it unloaded so a later '
          'attempt retries',
          name: 'ModerationLabelService',
          category: LogCategory.system,
        );
        return (
          events: collected,
          completeForPreview: completeForPreview,
          timedOut: false,
          noRelays: false,
          stop: LabelerHistoryStop.incomplete,
        );
      }

      until = oldest;
    }

    return (
      events: collected,
      completeForPreview: completeForPreview,
      timedOut: false,
      noRelays: false,
      stop: LabelerHistoryStop.complete,
    );
  }
}
