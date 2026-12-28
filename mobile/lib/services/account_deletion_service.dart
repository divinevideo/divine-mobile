// ABOUTME: Account deletion service implementing NIP-62 Request to Vanish
// ABOUTME: Handles network-wide account deletion by publishing kind 5 events for all user content
// ABOUTME: then the kind 62 event to Divine's relay, and to the others once it took it

import 'dart:convert';

import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:nostr_sdk/relay/publish_outcome.dart';
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:nostr_sdk/relay/relay_type.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/utils/relay_url_utils.dart';
import 'package:unified_logger/unified_logger.dart';

/// User-facing class of an account deletion failure.
enum DeleteAccountFailureReason {
  notAuthenticated,
  noPubkey,
  signingFailed,
  vanishNotConfirmed,
  accountRestricted,
  accountChanged,
  accountChangedAfterDeletion,
  unexpected,
}

/// Result of account deletion operation
class DeleteAccountResult {
  const DeleteAccountResult({
    required this.success,
    this.failureReason,
    this.diagnosticError,
    this.deleteEventId,
    this.deletedEventsCount = 0,
    this.contentQueryFailed = false,
    this.contentDeletionIncomplete = false,
  });

  final bool success;
  final DeleteAccountFailureReason? failureReason;

  /// Diagnostic detail for logs/tests only. UI must localize [failureReason].
  final String? diagnosticError;

  final String? deleteEventId;

  /// Number of events whose kind-5 deletion request a relay accepted or already
  /// had — not merely the number we managed to write to a socket.
  final int deletedEventsCount;

  /// True when a relay outside Divine could not be reached or read, or the
  /// events saved on this device could not be read, so the kind-5 sweep may
  /// have covered only part of the user's existing content.
  ///
  /// The vanish request may still have been published, so the caller must tell
  /// the user their existing content may not all have been individually
  /// requested for deletion rather than reporting an unqualified success.
  final bool contentQueryFailed;

  /// True when the read of a relay outside Divine, or of the events saved on
  /// this device, stopped before its end, or when a relay that may hold an
  /// event did not accept the kind-5 request naming it.
  final bool contentDeletionIncomplete;

  factory DeleteAccountResult.createSuccess(
    String deleteEventId, {
    int deletedEventsCount = 0,
    bool contentQueryFailed = false,
    bool contentDeletionIncomplete = false,
  }) => DeleteAccountResult(
    success: true,
    deleteEventId: deleteEventId,
    deletedEventsCount: deletedEventsCount,
    contentQueryFailed: contentQueryFailed,
    contentDeletionIncomplete: contentDeletionIncomplete,
  );

  factory DeleteAccountResult.failure(
    DeleteAccountFailureReason reason, {
    String? diagnosticError,
  }) => DeleteAccountResult(
    success: false,
    failureReason: reason,
    diagnosticError: diagnosticError,
  );
}

/// Thrown when the signed-in account changes before the vanish request is
/// confirmed, so cleanup must not continue for a different account.
class AccountChangedDuringDeletion implements Exception {
  const AccountChangedDuringDeletion();

  @override
  String toString() => 'AccountChangedDuringDeletion';
}

/// Thrown when the signed-in account changes after a relay confirms any
/// deletion request. Network deletion has begun, but account-bound cleanup must
/// stop before it can target the newly signed-in account.
class AccountChangedAfterDeletion implements Exception {
  const AccountChangedAfterDeletion();

  @override
  String toString() => 'AccountChangedAfterDeletion';
}

class _VanishPublishConfig {
  const _VanishPublishConfig({
    required this.maxAttempts,
    required this.timeout,
    required this.retryDelays,
  }) : assert(maxAttempts > 0, 'maxAttempts must be at least 1');

  final int maxAttempts;
  final Duration timeout;
  final List<Duration> retryDelays;
}

class _PreparedDeletionBatch {
  const _PreparedDeletionBatch({
    required this.event,
    required this.deletedKind,
    required this.deletedEventCount,
    required this.holders,
  });

  final Event event;
  final int deletedKind;
  final int deletedEventCount;

  /// The target relays that have to accept this batch: the ones that returned
  /// an event it names, or all of them when it names one no relay returned.
  ///
  /// Empty when only Divine's relay returned its events, so any relay will do.
  final List<String> holders;
}

class _PreparedDeletionSweep {
  const _PreparedDeletionSweep({
    required this.batches,
    required this.targetRelays,
    required this.totalEventCount,
  });

  final List<_PreparedDeletionBatch> batches;
  final List<String> targetRelays;
  final int totalEventCount;
}

/// Service for deleting user's entire Nostr account via NIP-62
class AccountDeletionService {
  AccountDeletionService({
    required NostrClient nostrService,
    required AuthService authService,
    Future<void> Function(Duration duration)? retryDelay,
  }) : _nostrService = nostrService,
       _authService = authService,
       _retryDelay = retryDelay ?? Future<void>.delayed;

  final NostrClient _nostrService;
  final AuthService _authService;
  final Future<void> Function(Duration duration) _retryDelay;

  static const _vanishPublish = _VanishPublishConfig(
    maxAttempts: 3,
    timeout: Duration(seconds: 30),
    retryDelays: [Duration(seconds: 2), Duration(seconds: 5)],
  );

  /// How long the kind 62 may take to reach the other relays. Short, because
  /// the app saves that the deletion started only afterwards.
  static const _vanishForwardTimeout = Duration(seconds: 5);
  static const _interBatchDelay = Duration(milliseconds: 500);
  static const _rateLimitRetryDelay = Duration(minutes: 1);

  /// How many times one deletion waits [_rateLimitRetryDelay]. The person
  /// cannot leave the progress sheet meanwhile, and the kind 62 has yet to go
  /// out.
  static const _maxRateLimitWaits = 2;

  /// The most bytes of `e` and `a` tags one kind 5 carries.
  ///
  /// strfry, which many public relays run, refuses an event over 65,536 bytes
  /// or 2,000 tags unless configured otherwise. This leaves 8 KB for the rest
  /// of the event, and runs out long before 2,000 tags do.
  static const int _maxDeletionTagBytes = 56 * 1024;
  static const _sweepPageTimeout = Duration(seconds: 30);

  /// The most saved events the sweep reads. Without a limit of its own a cache
  /// read returns 100.
  static const _savedEventLimit = 10000;

  /// Kinds this flow's own deletion machinery produces, excluded from the sweep.
  ///
  /// NIP-09: "Publishing a deletion request event against a deletion request has
  /// no effect." NIP-62 states the same for a request to vanish. Sweeping them
  /// asks relays to delete this flow's own kind-5 requests and the vanish
  /// request itself, which grows the `e`-tag list on every retry for no
  /// protocol effect — and asks the network to retract a legally-framed vanish.
  static const _kindsExcludedFromSweep = {5, 62};

  /// Inclusive lower bound of the NIP-01 addressable (parameterized replaceable)
  /// range. Deletions for these kinds need an `a` tag, not just `e`.
  static const _addressableKindMin = 30000;
  static const _addressableKindMax = 39999;

  /// Aborts (via [AccountChangedDuringDeletion]) if [expectedPubkey] is set and
  /// no longer matches the live signer. Called immediately before every
  /// destructive sign/publish and after each awaited deletion outcome so a
  /// mid-flight account switch can't continue cleanup for a different account.
  void _assertSignerMatches(String? expectedPubkey) {
    if (expectedPubkey != null &&
        _authService.currentPublicKeyHex != expectedPubkey) {
      throw const AccountChangedDuringDeletion();
    }
  }

  void _assertSignerStillMatches(
    String? expectedPubkey, {
    required bool anyConfirmed,
  }) {
    try {
      _assertSignerMatches(expectedPubkey);
    } on AccountChangedDuringDeletion {
      if (anyConfirmed) {
        throw const AccountChangedAfterDeletion();
      }
      rethrow;
    }
  }

  /// Delete user's account using NIP-62 Request to Vanish
  /// First asks the relays outside Divine to delete the user's events (kind 5)
  /// Then publishes kind 62 account deletion request to Divine's relay, and to
  /// the other relays once Divine's has taken it
  Future<DeleteAccountResult> deleteAccount({
    String? customReason,
    void Function(int current, int total)? onProgress,
    String? expectedPubkey,
  }) async {
    var deletedCount = 0;
    var kind5DeletionIncomplete = false;
    try {
      if (!_authService.isAuthenticated) {
        return DeleteAccountResult.failure(
          DeleteAccountFailureReason.notAuthenticated,
          diagnosticError: 'Not authenticated',
        );
      }

      final pubkey = _authService.currentPublicKeyHex;
      if (pubkey == null || pubkey.isEmpty) {
        return DeleteAccountResult.failure(
          DeleteAccountFailureReason.noPubkey,
          diagnosticError: 'No pubkey available',
        );
      }
      if (expectedPubkey != null && pubkey != expectedPubkey) {
        return DeleteAccountResult.failure(
          DeleteAccountFailureReason.accountChanged,
          diagnosticError: 'Signed-in account changed; deletion aborted',
        );
      }

      final reason =
          customReason ?? 'User requested account deletion via Divine app';

      Log.info(
        'Starting account deletion for pubkey: ${pubkeyForLogs(pubkey)}',
        name: 'AccountDeletionService',
        category: LogCategory.system,
      );

      final sweep = await _fetchSweepTargets(pubkey);
      final allUserEvents = sweep.events;

      Log.info(
        'Found ${allUserEvents.length} events to delete',
        name: 'AccountDeletionService',
        category: LogCategory.system,
      );

      _PreparedDeletionSweep? preparedSweep;
      // Without a relay to name, the requests would go to every relay.
      if (allUserEvents.isNotEmpty && sweep.targetRelays.isNotEmpty) {
        preparedSweep = await _prepareDeletionEventsForAll(
          allUserEvents,
          reason,
          holders: sweep.holders,
          targetRelays: sweep.targetRelays,
          expectedPubkey: expectedPubkey,
        );
        if (preparedSweep == null) {
          return DeleteAccountResult.failure(
            DeleteAccountFailureReason.signingFailed,
            diagnosticError: 'Failed to prepare deletion events',
          );
        }
      }

      // Sign the network-wide vanish only after every kind-5 fallback event is
      // signed. Its created_at must cover those earlier events, while preparing
      // every signature up front ensures signing failure cannot follow an
      // irreversible publish.
      final event = await createNip62Event(
        reason: reason,
        expectedPubkey: expectedPubkey,
      );

      if (event == null) {
        return DeleteAccountResult.failure(
          DeleteAccountFailureReason.signingFailed,
          diagnosticError: 'Failed to create deletion event',
        );
      }

      if (preparedSweep != null) {
        final deletion = await _publishPreparedDeletionSweep(
          preparedSweep,
          expectedPubkey: expectedPubkey,
          onProgress: onProgress,
        );
        deletedCount = deletion.confirmedCount;
        kind5DeletionIncomplete = deletion.incomplete;

        Log.info(
          'Published $deletedCount NIP-09 deletion requests',
          name: 'AccountDeletionService',
          category: LogCategory.system,
        );
      }

      // Final guard immediately before the irreversible kind-62 publish.
      _assertSignerMatches(expectedPubkey);
      // Await the relay `OK` rather than the socket write: this event is
      // irreversible and legally framed, so "a WebSocket accepted the frame" is
      // not good enough evidence to report deletion to the user.
      //
      // Divine's servers start the deletion only once their own relay has this
      // event, so that relay has to take it before any other is asked.
      final outcome = await _publishVanishToDivineRelay(
        event,
        expectedPubkey: expectedPubkey,
      );

      if (outcome.failed && !_isAlreadyVanishedOutcome(outcome)) {
        Log.error(
          "NIP-62 deletion request not confirmed by Divine's relay: "
          '${outcome.summary}',
          name: 'AccountDeletionService',
          category: LogCategory.system,
        );
        return DeleteAccountResult.failure(
          isAccountRestrictedOutcome(
                outcome,
                trustedRelayUrl: _nostrService.defaultRelayUrl,
              )
              ? DeleteAccountFailureReason.accountRestricted
              : DeleteAccountFailureReason.vanishNotConfirmed,
          diagnosticError: outcome.summary,
        );
      }

      Log.info(
        outcome.confirmed
            ? 'NIP-62 deletion request confirmed by relay(s): '
                  '${outcome.acceptedBy}'
            : 'NIP-62 deletion already accepted by relay(s): '
                  '${outcome.rejectionCategories}',
        name: 'AccountDeletionService',
        category: LogCategory.system,
      );

      await _publishVanishToOtherRelays(event);
      _assertSignerStillMatches(expectedPubkey, anyConfirmed: true);

      return DeleteAccountResult.createSuccess(
        event.id,
        deletedEventsCount: deletedCount,
        contentQueryFailed: sweep.queryFailed,
        contentDeletionIncomplete: sweep.incomplete || kind5DeletionIncomplete,
      );
    } on AccountChangedAfterDeletion {
      Log.warning(
        'Deletion cleanup aborted: signed-in account changed after a '
        'deletion request was confirmed',
        name: 'AccountDeletionService',
        category: LogCategory.auth,
      );
      return DeleteAccountResult.failure(
        DeleteAccountFailureReason.accountChangedAfterDeletion,
        diagnosticError:
            'Signed-in account changed after deletion confirmation; '
            'account-bound cleanup stopped',
      );
    } on AccountChangedDuringDeletion {
      Log.warning(
        'Deletion aborted: signed-in account changed mid-flight',
        name: 'AccountDeletionService',
        category: LogCategory.auth,
      );
      return DeleteAccountResult.failure(
        deletedCount > 0
            ? DeleteAccountFailureReason.accountChangedAfterDeletion
            : DeleteAccountFailureReason.accountChanged,
        diagnosticError: deletedCount > 0
            ? 'Signed-in account changed after deletion confirmation; '
                  'account-bound cleanup stopped'
            : 'Signed-in account changed; deletion aborted',
      );
    } catch (e) {
      Log.error(
        'Account deletion failed: $e',
        name: 'AccountDeletionService',
        category: LogCategory.system,
      );
      return DeleteAccountResult.failure(
        DeleteAccountFailureReason.unexpected,
        diagnosticError: e.toString(),
      );
    }
  }

  Future<PublishOutcome> _publishVanishToDivineRelay(
    Event event, {
    String? expectedPubkey,
  }) async {
    PublishOutcome? lastOutcome;

    for (var attempt = 1; attempt <= _vanishPublish.maxAttempts; attempt++) {
      final outcome = await _nostrService.publishEventAwaitOk(
        event,
        targetRelays: [_nostrService.defaultRelayUrl],
        timeout: _vanishPublish.timeout,
      );
      _assertSignerStillMatches(
        expectedPubkey,
        anyConfirmed: outcome.confirmed || _isAlreadyVanishedOutcome(outcome),
      );

      if (outcome.confirmed || _isAlreadyVanishedOutcome(outcome)) {
        return outcome;
      }

      if (isAccountRestrictedOutcome(
        outcome,
        trustedRelayUrl: _nostrService.defaultRelayUrl,
      )) {
        return outcome;
      }

      lastOutcome = outcome;
      if (attempt == _vanishPublish.maxAttempts) {
        break;
      }

      Log.warning(
        'NIP-62 deletion request not confirmed on attempt $attempt/'
        '${_vanishPublish.maxAttempts}: ${outcome.summary}',
        name: 'AccountDeletionService',
        category: LogCategory.system,
      );
      await _retryDelay(_vanishPublish.retryDelays[attempt - 1]);
      _assertSignerMatches(expectedPubkey);
    }

    return lastOutcome!;
  }

  /// Sends the kind 62 [event] on to the person's other relays, once and
  /// without a result: the deletion has started whatever they answer.
  Future<void> _publishVanishToOtherRelays(Event event) async {
    final divineRelay = _nostrService.defaultRelayUrl;
    if (_nostrService.configuredRelays.every(
      (url) => relayUrlsEquivalent(url, divineRelay),
    )) {
      return;
    }

    try {
      final outcome = await _nostrService.publishEventAwaitOk(
        event,
        timeout: _vanishForwardTimeout,
      );
      Log.info(
        'NIP-62 deletion request passed on to the other relays: '
        '${outcome.summary}',
        name: 'AccountDeletionService',
        category: LogCategory.system,
      );
    } catch (e) {
      Log.warning(
        'NIP-62 deletion request not passed on to the other relays: $e',
        name: 'AccountDeletionService',
        category: LogCategory.system,
      );
    }
  }

  static bool _isAlreadyVanishedOutcome(PublishOutcome outcome) =>
      outcome.rejectedBy.values.any(_isAlreadyVanishedReason);

  static bool _isAlreadyVanishedReason(String reason) {
    final normalized = reason.toLowerCase();
    return normalized.startsWith('duplicate:') ||
        normalized.contains('already vanished') ||
        normalized.contains('already have this event');
  }

  /// The value of an event's first `d` tag, or `null` when it has none.
  ///
  /// An addressable event's coordinate is `kind:pubkey:d-tag`, so a missing `d`
  /// tag means the event has no addressable coordinate to delete.
  static String? _dTagOf(Event event) {
    for (final tag in event.tags) {
      if (tag.length >= 2 && tag[0] == 'd') {
        return tag[1];
      }
    }
    return null;
  }

  /// Whether relays are not expected to keep events of [kind] (NIP-01).
  static bool _isEphemeral(int kind) => kind >= 20000 && kind < 30000;

  /// The `kind:pubkey:d` address of [event], or `null` when it has none.
  static String? _addressOf(Event event) {
    final isAddressable =
        event.kind >= _addressableKindMin && event.kind <= _addressableKindMax;
    final dTag = isAddressable ? _dTagOf(event) : null;
    if (dTag == null || dTag.isEmpty) return null;
    return '${event.kind}:${event.pubkey}:$dTag';
  }

  /// Splits [events] into groups that each fit one kind 5; see
  /// [_maxDeletionTagBytes].
  static List<List<Event>> _groupsThatFit(List<Event> events) {
    final groups = <List<Event>>[];
    var bytes = 0;
    for (final event in events) {
      final address = _addressOf(event);
      final eventBytes = utf8
          .encode(
            jsonEncode([
              ['e', event.id],
              if (address != null) ['a', address],
            ]),
          )
          .length;
      if (groups.isEmpty || bytes + eventBytes > _maxDeletionTagBytes) {
        groups.add([]);
        bytes = 0;
      }
      groups.last.add(event);
      bytes += eventBytes;
    }
    return groups;
  }

  /// Fetch the user's events for the kind-5 sweep, and the relays it goes to.
  ///
  /// Only relays outside Divine need the sweep, since Divine's own act on the
  /// NIP-62 request. But a relay may leave events out of what it sends, so
  /// Divine's are read as well, and the events saved on this device are added.
  ///
  /// NIP-01 filters cannot express "every kind except these", so the read stays
  /// broad and [_kindsExcludedFromSweep] is applied here.
  ///
  /// `holders` names the relays that returned each event id. `queryFailed` and
  /// `incomplete` both mean events may be missing: a relay outside Divine, or
  /// this device's store, could not be read at all or was not read to its end.
  Future<
    ({
      List<Event> events,
      Map<String, Set<String>> holders,
      List<String> targetRelays,
      bool queryFailed,
      bool incomplete,
    })
  >
  _fetchSweepTargets(String pubkey) async {
    final outsideRelays = _nostrService.configuredRelays
        .where(
          (relay) =>
              !isDivineHostedRelayUrl(relay) &&
              _nostrService.isRelayAllowed(relay),
        )
        .toList(growable: false);
    List<String> connectedOutsideRelays() => outsideRelays
        .where(_nostrService.connectedRelays.contains)
        .toList(growable: false);

    if (connectedOutsideRelays().length < outsideRelays.length) {
      await _tryRead(
        'reconnect to the relays',
        _nostrService.retryDisconnectedRelays,
      );
    }
    if (connectedOutsideRelays().isEmpty) {
      Log.info(
        'Skipping NIP-09 sweep: none of ${outsideRelays.length} relays outside '
        'Divine is connected',
        name: 'AccountDeletionService',
        category: LogCategory.system,
      );
      return (
        events: const <Event>[],
        holders: const <String, Set<String>>{},
        targetRelays: const <String>[],
        queryFailed: outsideRelays.isNotEmpty,
        incomplete: false,
      );
    }

    final walks = await _readEachRelay(pubkey);
    final saved = await _tryRead(
      'read the events saved on this device',
      () => _nostrService.readCachedEvents(
        Filter(authors: [pubkey], limit: _savedEventLimit),
      ),
    );
    final events = {
      for (final event in saved ?? const <Event>[])
        if (!_isEphemeral(event.kind)) event.id: event,
    };
    final holders = <String, Set<String>>{};
    for (final MapEntry(key: relay, value: walk) in walks.entries) {
      for (final event in walk?.events ?? const <Event>[]) {
        events[event.id] = event;
        (holders[event.id] ??= {}).add(relay);
      }
    }
    final targets = events.values
        .where((event) => !_kindsExcludedFromSweep.contains(event.kind))
        .toList(growable: false);

    final targetRelays = connectedOutsideRelays();
    final queryFailed =
        saved == null ||
        targetRelays.length < outsideRelays.length ||
        outsideRelays.any((relay) => walks[relay] == null);
    final incomplete =
        outsideRelays.any((relay) => walks[relay]?.isComplete == false) ||
        (saved?.length ?? 0) >= _savedEventLimit;

    Log.debug(
      'Fetched ${events.length} events for user ${pubkeyForLogs(pubkey)} '
      '(${targets.length} sweep targets after excluding kinds '
      '${_kindsExcludedFromSweep.join(', ')})',
      name: 'AccountDeletionService',
      category: LogCategory.system,
    );
    if (queryFailed || incomplete) {
      final readToEnd = outsideRelays
          .where((relay) => walks[relay]?.isComplete ?? false)
          .length;
      Log.warning(
        'Some events of user ${pubkeyForLogs(pubkey)} may be missing from the '
        'NIP-09 sweep: of ${outsideRelays.length} relays outside Divine, '
        '${targetRelays.length} are connected and $readToEnd were read to '
        'their end; saved=${saved?.length}',
        name: 'AccountDeletionService',
        category: LogCategory.system,
      );
    }

    return (
      events: targets,
      holders: holders,
      targetRelays: targetRelays,
      queryFailed: queryFailed,
      incomplete: incomplete,
    );
  }

  /// Reads every event of [pubkey] each connected relay holds, by relay.
  ///
  /// A relay may end a read at its own cap without saying so, hence the pages.
  /// One that fails a page ends the read for every relay it is read with, so
  /// each is read on its own.
  Future<Map<String, PagedQueryResult?>> _readEachRelay(String pubkey) async {
    final relays = _nostrService.connectedRelays;
    final walks = await Future.wait([
      for (final relay in relays)
        _tryRead(
          'read the events on $relay',
          () => _nostrService.readAllEvents(
            Filter(authors: [pubkey]),
            pageTimeout: _sweepPageTimeout,
            tempRelays: [relay],
            relayTypes: RelayType.onlyTemp,
          ),
        ),
    ]);
    return Map.fromIterables(relays, walks);
  }

  /// Runs [read], or returns `null` when it throws, so one source that fails
  /// does not cost the sweep the others. The log says it failed to [action].
  Future<T?> _tryRead<T>(String action, Future<T> Function() read) async {
    try {
      return await read();
    } catch (e, stackTrace) {
      Log.error(
        'NIP-09 sweep failed to $action: $e',
        name: 'AccountDeletionService',
        category: LogCategory.system,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Sign every NIP-09 fallback event before any irreversible publish begins.
  Future<_PreparedDeletionSweep?> _prepareDeletionEventsForAll(
    List<Event> events,
    String reason, {
    required Map<String, Set<String>> holders,
    required List<String> targetRelays,
    String? expectedPubkey,
  }) async {
    final eventsByKind = <int, List<Event>>{};
    for (final event in events) {
      eventsByKind.putIfAbsent(event.kind, () => []).add(event);
    }

    final preparedBatches = <_PreparedDeletionBatch>[];
    for (final MapEntry(key: kind, value: kindEvents) in eventsByKind.entries) {
      for (final batchEvents in _groupsThatFit(kindEvents)) {
        final deleteEvent = await _createBatchDeleteEvent(
          events: batchEvents,
          kind: kind,
          reason: reason,
          expectedPubkey: expectedPubkey,
        );
        if (deleteEvent == null) {
          Log.error(
            'Failed to prepare batch deletion for kind $kind',
            name: 'AccountDeletionService',
            category: LogCategory.system,
          );
          return null;
        }
        preparedBatches.add(
          _PreparedDeletionBatch(
            event: deleteEvent,
            deletedKind: kind,
            deletedEventCount: batchEvents.length,
            holders: [
              for (final relay in targetRelays)
                if (batchEvents.any(
                  (event) => holders[event.id]?.contains(relay) ?? true,
                ))
                  relay,
            ],
          ),
        );
      }
    }

    return _PreparedDeletionSweep(
      batches: preparedBatches,
      targetRelays: targetRelays,
      totalEventCount: events.length,
    );
  }

  /// Publish a fully signed NIP-09 sweep.
  Future<({int confirmedCount, bool incomplete})> _publishPreparedDeletionSweep(
    _PreparedDeletionSweep sweep, {
    String? expectedPubkey,
    void Function(int current, int total)? onProgress,
  }) async {
    var successCount = 0;
    var incomplete = false;
    var rateLimitWaits = 0;
    // Relays that did not accept a request even when it was sent again. They
    // get no second try for later requests.
    final exhausted = <String>{};
    for (var batchIndex = 0; batchIndex < sweep.batches.length; batchIndex++) {
      final batch = sweep.batches[batchIndex];
      _assertSignerStillMatches(
        expectedPubkey,
        anyConfirmed: successCount > 0,
      );
      final outcome = await _nostrService.publishEventAwaitOk(
        batch.event,
        targetRelays: sweep.targetRelays,
      );
      if (isAccountRestrictedOutcome(
        outcome,
        trustedRelayUrl: _nostrService.defaultRelayUrl,
      )) {
        Log.warning(
          'Stopping batch deletion after the configured relay reported an '
          'account restriction',
          name: 'AccountDeletionService',
          category: LogCategory.system,
        );
        onProgress?.call(successCount, sweep.totalEventCount);
        return (confirmedCount: successCount, incomplete: true);
      }

      final accepted = {
        for (final relay in sweep.targetRelays)
          if (_accepted(outcome, relay)) relay,
      };
      final refusals = outcome.rejectionCategories;
      final sentAgain = [
        for (final relay
            in batch.holders.isEmpty && accepted.isEmpty
                ? sweep.targetRelays
                : batch.holders)
          if (!accepted.contains(relay) &&
              !exhausted.contains(relay) &&
              _mayStillAccept(refusals[relay]))
            relay,
      ];
      if (rateLimitWaits < _maxRateLimitWaits &&
          sentAgain.any((relay) => refusals[relay] == 'rate-limited')) {
        rateLimitWaits++;
        await _retryDelay(_rateLimitRetryDelay);
      }
      for (final relay in sentAgain) {
        _assertSignerStillMatches(
          expectedPubkey,
          anyConfirmed: accepted.isNotEmpty || successCount > 0,
        );
        // One relay at a time: a publish settles a second after its first
        // answer, and misses the acceptance of a slower relay.
        final again = await _nostrService.publishEventAwaitOk(
          batch.event,
          targetRelays: [relay],
        );
        (_accepted(again, relay) ? accepted : exhausted).add(relay);
        refusals.addAll(again.rejectionCategories);
      }
      _assertSignerStillMatches(
        expectedPubkey,
        anyConfirmed: accepted.isNotEmpty || successCount > 0,
      );

      if (accepted.isNotEmpty) {
        successCount += batch.deletedEventCount;
        Log.debug(
          'Batch deletion for ${batch.deletedEventCount} events '
          'of kind ${batch.deletedKind} '
          'confirmed by $accepted',
          name: 'AccountDeletionService',
          category: LogCategory.system,
        );
      }
      final missing = batch.holders.toSet().difference(accepted);
      if (accepted.isEmpty || missing.isNotEmpty) {
        incomplete = true;
        Log.warning(
          'Batch deletion for kind ${batch.deletedKind} not confirmed by '
          '${missing.isEmpty ? 'any relay' : missing}; refusals: $refusals',
          name: 'AccountDeletionService',
          category: LogCategory.system,
        );
      }

      onProgress?.call(successCount, sweep.totalEventCount);
      if (batchIndex < sweep.batches.length - 1) {
        await _retryDelay(_interBatchDelay);
        _assertSignerStillMatches(
          expectedPubkey,
          anyConfirmed: successCount > 0,
        );
      }
    }

    return (confirmedCount: successCount, incomplete: incomplete);
  }

  /// Whether [relay] took the event of [outcome], or has nothing left for it to
  /// delete.
  static bool _accepted(PublishOutcome outcome, String relay) =>
      outcome.acceptedBy.contains(relay) ||
      _isAlreadyVanishedReason(outcome.rejectedBy[relay] ?? '');

  /// Whether a relay that gave this [refusal] may still take the event when it
  /// is sent again: it gave none, was still signing the account in, or limits
  /// how fast it takes events.
  static bool _mayStillAccept(String? refusal) =>
      const {null, 'auth-required', 'rate-limited'}.contains(refusal);

  /// Create NIP-09 kind 5 deletion event for multiple events of the same kind
  Future<Event?> _createBatchDeleteEvent({
    required List<Event> events,
    required int kind,
    required String reason,
    String? expectedPubkey,
  }) async {
    try {
      if (!_authService.isAuthenticated) {
        return null;
      }

      final tags = <List<String>>[];

      // Addressable kinds need an `a` tag as well as `e`. NIP-09: "When an `a`
      // tag is used, relays SHOULD delete all versions of the replaceable event
      // up to the `created_at`." With `e` alone, every prior version of an
      // edited video survives on a relay that implements NIP-09 but not NIP-62
      // — which is exactly the population this sweep exists to serve.
      final addressableIds = <String>{};

      for (final event in events) {
        tags.add(['e', event.id]);
        final address = _addressOf(event);
        if (address != null) addressableIds.add(address);
      }

      for (final addressableId in addressableIds) {
        tags.add(['a', addressableId]);
      }

      tags.add(['k', kind.toString()]);

      // Immediately before signing the kind-5 deletion for this account.
      _assertSignerMatches(expectedPubkey);
      final signedEvent = await _authService.createAndSignEvent(
        kind: 5,
        content: reason,
        tags: tags,
      );

      return signedEvent;
    } on AccountChangedDuringDeletion {
      rethrow;
    } catch (e) {
      Log.error(
        'Failed to create batch delete event: $e',
        name: 'AccountDeletionService',
        category: LogCategory.system,
      );
      return null;
    }
  }

  /// Create NIP-62 kind 62 event with ALL_RELAYS tag
  Future<Event?> createNip62Event({
    required String reason,
    String? expectedPubkey,
  }) async {
    try {
      if (!_authService.isAuthenticated) {
        Log.error(
          'Cannot create NIP-62 event: not authenticated',
          name: 'AccountDeletionService',
          category: LogCategory.system,
        );
        return null;
      }

      final pubkey = _authService.currentPublicKeyHex;
      if (pubkey == null || pubkey.isEmpty) {
        Log.error(
          'Cannot create NIP-62 event: no pubkey available',
          name: 'AccountDeletionService',
          category: LogCategory.system,
        );
        return null;
      }

      // NIP-62 requires relay tag with ALL_RELAYS for network-wide deletion
      final tags = <List<String>>[
        ['relay', 'ALL_RELAYS'],
      ];

      Log.info(
        'Creating NIP-62 event with pubkey: ${pubkeyForLogs(pubkey)}, kind: 62, reason: $reason',
        name: 'AccountDeletionService',
        category: LogCategory.system,
      );

      // Immediately before signing the network-wide kind-62 vanish.
      _assertSignerMatches(expectedPubkey);
      // Create and sign event via AuthService
      final signedEvent = await _authService.createAndSignEvent(
        kind: 62, // NIP-62 account deletion kind
        content: reason,
        tags: tags,
      );

      if (signedEvent == null) {
        Log.error(
          'Failed to create and sign NIP-62 event',
          name: 'AccountDeletionService',
          category: LogCategory.system,
        );
        return null;
      }

      Log.info(
        'Created NIP-62 deletion event (kind 62): ${signedEvent.id}',
        name: 'AccountDeletionService',
        category: LogCategory.system,
      );

      return signedEvent;
    } on AccountChangedDuringDeletion {
      rethrow;
    } catch (e, stackTrace) {
      Log.error(
        'Failed to create NIP-62 event: $e\nStack trace: $stackTrace',
        name: 'AccountDeletionService',
        category: LogCategory.system,
      );
      return null;
    }
  }
}
