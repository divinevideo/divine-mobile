// ABOUTME: Bounded label history with explicit network completeness evidence.
// ABOUTME: Retains partial warnings while keeping known gaps ineligible for previews.
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:nostr_sdk/relay/paged_read_cursor.dart';
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:openvine/constants/nostr_event_kinds.dart';
import 'package:unified_logger/unified_logger.dart';

enum LabelerHistoryStop { complete, incomplete, cancelled }

typedef LabelerHistoryResult = ({
  List<Event> events,
  // The first page's network cohort, retained only after a completed walk.
  Set<String> coveredRelays,
  bool completeForPreview,
  // A settled authorization restriction prevents absence certification, but
  // does not make a healthy live subscription to this author unusable.
  bool authRestricted,
  // Reached the positive traversal's end, independently of global absence proof.
  bool positiveHistoryComplete,
  bool timedOut,
  bool noRelays,
  LabelerHistoryStop stop,
});

extension LabelerHistoryDiagnostics on LabelerHistoryResult {
  String get incompleteReason => noRelays || timedOut
      ? 'noRelays: $noRelays, timedOut: $timedOut'
      : 'history walk stopped before the relay reported completion, '
            'see the warning above';
}

class ModerationLabelHistoryReader {
  const ModerationLabelHistoryReader({
    required this.readPage,
    required int pageSize,
    required int maxPages,
    required Duration budget,
  }) : _labelerHistoryPageSize = pageSize,
       _maxLabelerHistoryPages = maxPages,
       _labelerHistoryBudget = budget;
  ModerationLabelHistoryReader.fromClient(
    NostrClient client, {
    required int pageSize,
    required int maxPages,
    required Duration budget,
  }) : this(
         readPage: (filters) => client.readEvents(
           filters,
           requireAllRelaysSettled: true,
           preserveAllPageEvents: true,
         ),
         pageSize: pageSize,
         maxPages: maxPages,
         budget: budget,
       );

  final Future<QueryResult> Function(List<Filter>) readPage;
  final int _labelerHistoryPageSize;
  final int _maxLabelerHistoryPages;
  final Duration _labelerHistoryBudget;
  Future<LabelerHistoryResult> read(
    String pubkey, {
    required bool Function() isCurrent,
    bool Function()? canContinue,
  }) async {
    final collected = <Event>[];
    final seenIds = <String>{};
    int? until;
    List<String>? firstSentTo;
    var previousRelays = <QueryRelaySummary>[];
    var pages = 0;
    var completeForPreview = true;
    var authRestricted = false;
    final elapsed = Stopwatch()..start();

    while (true) {
      // dispose() and _unloadLabeler() cannot cancel a page already awaited,
      // so re-check between pages rather than keep querying the shared client
      // on behalf of a labeler nothing wants any more.
      if (!isCurrent() || canContinue?.call() == false) {
        return (
          events: collected,
          coveredRelays: <String>{},
          completeForPreview: completeForPreview,
          authRestricted: authRestricted,
          positiveHistoryComplete: false,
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
          coveredRelays: <String>{},
          completeForPreview: completeForPreview,
          authRestricted: authRestricted,
          positiveHistoryComplete: false,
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
          coveredRelays: <String>{},
          completeForPreview: completeForPreview,
          authRestricted: authRestricted,
          positiveHistoryComplete: false,
          timedOut: false,
          noRelays: false,
          stop: LabelerHistoryStop.incomplete,
        );
      }

      // Keep network completion evidence: plain EOSE can conceal an internal
      // relay cap, including one below its advertised or requested limit.
      final result = await readPage([
        Filter(
          authors: [pubkey],
          kinds: [NostrEventKinds.label],
          limit: _labelerHistoryPageSize,
          until: until,
        ),
      ]);

      // Cached warnings remain useful even when network coverage is partial.
      // Only the pool's per-relay summaries may determine the network cursor.
      for (final event in result.events) {
        if (seenIds.add(event.id)) collected.add(event);
      }

      authRestricted =
          authRestricted ||
          result.authRestrictedRelays.isNotEmpty ||
          result.relays.any((relay) => relay.authRestricted);
      if (authRestricted) completeForPreview = false;

      final sentTo = result.sentTo;
      final ignoredCursor =
          until != null &&
          result.events.any((event) => event.createdAt > until!);
      final incomplete =
          ignoredCursor ||
          !result.isComplete ||
          result.unsentNetworkRelayCount > 0 ||
          result.unansweredRelayCount > 0 ||
          result.answeredNetworkRelayCount == 0 ||
          result.rateLimitedRelayCount > 0 ||
          result.closedRelayReasons.isNotEmpty ||
          sentTo == null ||
          sentTo.isEmpty;
      if (incomplete) {
        return (
          events: collected,
          coveredRelays: <String>{},
          completeForPreview: completeForPreview,
          authRestricted: authRestricted,
          positiveHistoryComplete: false,
          timedOut: result.endedBy != QueryEnd.noRelay,
          noRelays: result.endedBy == QueryEnd.noRelay,
          stop: LabelerHistoryStop.incomplete,
        );
      }

      firstSentTo ??= sentTo;
      final step = nextPagedReadStep(
        cursor: until,
        since: null,
        relays: result.relays,
        previousRelays: previousRelays,
        sentTo: sentTo,
        firstSentTo: firstSentTo,
        settled: result.isComplete,
        confirmedExhaustive: result.confirmedExhaustive,
        possiblyCapped: result.possiblyCapped,
        cappedWithoutEvents: result.cappedWithoutEvents,
        requireBoundaryEvidence: true,
        continueAfterAuth: true,
        authRestrictedRelays: result.authRestrictedRelays,
      );
      previousRelays = result.relays;
      switch (step) {
        case ReadPageAt():
          until = step.until;
        case EndPagedRead(isComplete: true):
        case EndPagedRead(authorizationGapOnly: true):
          return (
            events: collected,
            coveredRelays: authRestricted
                ? <String>{}
                : Set<String>.unmodifiable(firstSentTo),
            completeForPreview: completeForPreview,
            authRestricted: authRestricted,
            positiveHistoryComplete: true,
            timedOut: false,
            noRelays: false,
            stop: authRestricted
                ? LabelerHistoryStop.incomplete
                : LabelerHistoryStop.complete,
          );
        case EndPagedRead(:final saturatedAt?):
          // A timestamp-only filter cannot retrieve the rest of this bucket.
          // Keep walking older history for warnings, but never let a later
          // exhausted page erase the gap for preview eligibility.
          Log.warning(
            'Labeler ${pubkeyForLogs(pubkey)} has a capped page at '
            'created_at $saturatedAt; paging past that second may omit labels '
            'sharing it',
            name: 'ModerationLabelService',
            category: LogCategory.system,
          );
          completeForPreview = false;
          until = saturatedAt - 1;
        case EndPagedRead():
          return (
            events: collected,
            coveredRelays: <String>{},
            completeForPreview: completeForPreview,
            authRestricted: authRestricted,
            positiveHistoryComplete: false,
            timedOut: false,
            noRelays: false,
            stop: LabelerHistoryStop.incomplete,
          );
      }
    }
  }
}
