// ABOUTME: Persists push notification preferences and syncs them to the push service
// ABOUTME: Keeps storage and remote update logic out of the settings UI

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/models/notification_preferences.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/services/dm_ticket_registration.dart';
import 'package:openvine/services/notification_preferences_store.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

export 'package:openvine/services/dm_ticket_registration.dart';
export 'package:openvine/services/notification_preferences_store.dart';

/// Why a ticket publish must go out even when nothing changed. Ordered: a
/// later value overrides an earlier one when both are pending.
enum _TicketForce {
  /// Only a change is published.
  none,

  /// The previous publication is recent; check fresh local state before a relay read.
  recentStart,

  /// The first state of this app run, while DM alerts are on.
  appStart,

  /// A consent publish just went out, while DM alerts are on or this device
  /// has published ticket fields before.
  afterConsent,
}

/// How a ticket publish ended.
enum _TicketOutcome {
  /// The published state already matched; nothing was sent.
  unchanged,

  /// A new kind 3083 was confirmed.
  published,

  /// A forced publish repeated the state the relay already held, so there is
  /// nothing to read back.
  republished,

  /// Ticket registration is switched off and there was nothing to take
  /// back; what is held back waits for the switch.
  disabled,

  /// Nothing was published; the attempt is retried.
  failed,
}

enum NotificationPreferencesSyncOutcome {
  nothingToDrain,
  publishedAndCleared,
  stillDirty,

  /// Nothing was sent: this device hasn't read the account's choices yet. They
  /// go out by themselves once it has.
  awaitingAccount,
}

class _PreferenceDeliveryIntent {
  _PreferenceDeliveryIntent(this.preferences, this.owner);

  final NotificationPreferences preferences;
  final AccountPreferenceWriteLease? owner;
  bool? deliveredAsProtectedMinor;
  bool persisted = false;

  bool isDeliveredFor({required bool isProtectedMinor}) =>
      deliveredAsProtectedMinor == isProtectedMinor;

  bool get isCurrent => owner?.isCurrent ?? true;
}

class NotificationPreferencesService {
  /// How long a changed setting, or a protected minor's summarized delivery,
  /// waits for the account's choices. The push service replaces them all.
  static const Duration accountReadGrace = Duration(seconds: 5);

  /// The longest pause before a relay that did not answer is asked again for
  /// the choices an account published earlier.
  static const Duration maxImportPause = Duration(minutes: 1);

  static const String ticketsPublishedPrefix =
      DmTicketDeliveryStore.ticketsPublishedPrefix;
  static String ticketsPublishedStorageKey(String pubkey) =>
      DmTicketDeliveryStore.ticketsPublishedStorageKey(pubkey);
  static String encodeTicketDelivery(DmTicketDelivery delivery) =>
      DmTicketDeliveryStore.encodeTicketDelivery(delivery);
  static DmTicketDelivery? decodeTicketDelivery(Object? stored) =>
      DmTicketDeliveryStore.decodeTicketDelivery(stored);

  NotificationPreferencesService({
    required NotificationPreferencesStore store,
    required String? Function() currentPubkey,
    required Future<bool> Function(String pubkey, NotificationPreferences prefs)
    publishPreferences,
    AccountPreferenceStore? accountPreferences,
    void Function(String pubkey)? onStillDirty,
    DmTicketRegistration? dmTickets,
    bool Function()? isProtectedMinor,
    Future<NotificationPreferences?>? Function(String pubkey)?
    fetchPublishedPreferences,
  }) : _dmTickets = dmTickets,
       _isProtectedMinor = isProtectedMinor ?? (() => false),
       _accountPreferences = accountPreferences,
       _store = store,
       _currentPubkey = currentPubkey,
       _publishPreferences = publishPreferences,
       _fetchPublishedPreferences = fetchPublishedPreferences,
       _onStillDirty = onStillDirty {
    _accountSubscription = _accountPreferences?.changes.listen((_) {
      _refreshTicketConsent();
      unawaited(_importPublishedChoices());
      _accountChanged();
      _notifyPreferenceChanged();
    });
    _ticketSubscription = dmTickets?.registeredHashes.listen(
      _ticketHashesChanged,
      onError: (Object error, StackTrace stackTrace) => _logTicketFailure(
        'Push ticket state feed failed',
        error,
        stackTrace,
      ),
    );
  }

  /// Logs [failure] of DM push-ticket work by [error]'s type alone, with
  /// [stackTrace]. A programming error, as [asReportableError] classifies
  /// it, also goes to crash reporting as a stand-in naming only that type:
  /// the error itself can quote ticket hashes.
  static void _logTicketFailure(
    String failure,
    Object error,
    StackTrace stackTrace,
  ) {
    final message = '$failure: ${error.runtimeType}';
    Log.warning(
      message,
      name: 'NotificationPreferencesService',
      category: LogCategory.system,
      stackTrace: stackTrace,
    );
    final context = 'NotificationPreferencesService $failure';
    // Only the verdict is used: the wrapper it returns holds the error.
    if (asReportableError(error, context: context) == null) return;
    unawaited(
      detachedFailureReporter.recordError(
        Reportable(StateError(message), context: context),
        stackTrace,
        reason: sanitizeForCrashReport(context),
      ),
    );
  }

  final DmTicketRegistration? _dmTickets;

  /// Whether the signed-in account is a protected minor, by its last-known
  /// status. Read only while that account is known to be the current one.
  final bool Function() _isProtectedMinor;
  StreamSubscription<DmTicketHashes>? _ticketSubscription;

  /// The latest ticket state of each account, once its history drained.
  final _localTicketStates = <String, DmTicketHashes>{};

  /// Track the wire coverage separately from the local input already evaluated.
  /// A duplicate saturated feed need not publish or read the same list again.
  final _deliveredTicketStates =
      <
        String,
        ({
          DmTicketHashes state,
          DmTicketHashes observed,
          bool Function() isCurrent,
        })
      >{};
  final _ticketTimers = <String, Timer>{};

  /// Why the scheduled ticket publish of each account must publish even an
  /// unchanged state.
  final _ticketForce = <String, _TicketForce>{};

  /// Accounts whose ticket state this run has already republished once.
  final _ticketsStarted = <String>{};

  /// Accounts whose ticket publish ran out of quick retries; the next
  /// readiness-driven drain tries again.
  final _ticketsPending = <String>{};

  bool _isTicketRestricted(String pubkey) =>
      _dmTickets?.restrictionOf?.call(pubkey) ??
      _localTicketStates[pubkey]?.restricted ??
      false;

  static bool _sameSet(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  static bool _sameTicketState(DmTicketHashes a, DmTicketHashes b) =>
      a.restricted == b.restricted &&
      _sameSet(a.active, b.active) &&
      _sameSet(a.revoked, b.revoked) &&
      _sameSet(a.withheld, b.withheld);

  /// Stored in place of a fingerprint after a publish that carried only
  /// revocations, the switch being off. No fingerprint equals it.
  static const _revocationsOnlyState = 'revocations-only';

  void _ticketHashesChanged(DmTicketHashes update) {
    if (_disposed) return;
    _localTicketStates[update.owner] = update;
    if (_ticketsStarted.add(update.owner)) {
      final dmTickets = _dmTickets!;
      final last = dmTickets.lastPublished(update.owner);
      final sinceLast = last == null
          ? null
          : dmTickets.now().difference(last.at);
      // A clock set back makes the last publish look like the future: treat
      // it as stale rather than trust it.
      final recent =
          sinceLast != null &&
          !sinceLast.isNegative &&
          sinceLast < DmTicketRegistration.republishInterval;
      // The full lists go out again at most once a day, so a push
      // service that lost them, or never saw this account, gets them back.
      _scheduleTicketPublish(
        update.owner,
        attempt: 0,
        force: recent ? _TicketForce.recentStart : _TicketForce.appStart,
      );
      return;
    }
    final delivered = _deliveredTicketStates[update.owner];
    if (delivered != null &&
        delivered.isCurrent() &&
        _sameTicketState(delivered.observed, update)) {
      return;
    }
    _scheduleTicketPublish(update.owner, attempt: 0);
  }

  /// Tells the publisher the ticket registration switch
  /// ([DmTicketRegistration.enabled]) may have changed. Turned on, the
  /// tickets held back while it was off are registered now, not at the next
  /// readiness-driven drain. Anything else, such as another flag changing,
  /// does nothing.
  void ticketRegistrationSwitchChanged() {
    final dmTickets = _dmTickets;
    if (dmTickets == null || _disposed) return;
    final enabled = dmTickets.enabled();
    final was = _ticketRegistrationEnabled;
    _ticketRegistrationEnabled = enabled;
    if (!enabled || (was ?? true)) return;
    for (final pubkey in _localTicketStates.keys.toList()) {
      _ticketsPending.remove(pubkey);
      _scheduleTicketPublish(pubkey, attempt: 0);
    }
  }

  // The switch as last seen by a delivery or a change notice; `null` before
  // either.
  bool? _ticketRegistrationEnabled;

  void _scheduleTicketPublish(
    String pubkey, {
    required int attempt,
    _TicketForce force = _TicketForce.none,
  }) {
    final dmTickets = _dmTickets;
    if (dmTickets == null || _disposed) return;
    if (!_localTicketStates.containsKey(pubkey)) return;
    final pending = _ticketForce[pubkey] ?? _TicketForce.none;
    _ticketForce[pubkey] = force.index > pending.index ? force : pending;
    _ticketTimers.remove(pubkey)?.cancel();
    _ticketTimers[pubkey] = Timer(dmTickets.debounce, () {
      _ticketTimers.remove(pubkey);
      final force = _ticketForce.remove(pubkey) ?? _TicketForce.none;
      unawaited(_republishTicketHashes(pubkey, attempt: attempt, force: force));
    });
  }

  /// Publishes the account's ticket state. Never throws; a failure is retried
  /// [DmTicketRegistration.maxRetries] times, then left to the next
  /// readiness-driven drain.
  Future<void> _republishTicketHashes(
    String pubkey, {
    required int attempt,
    required _TicketForce force,
  }) async {
    bool isCurrent() => !_disposed && _currentPubkey() == pubkey;
    var outcome = _TicketOutcome.failed;
    try {
      if (!isCurrent()) return;
      outcome = await _deliverTickets(pubkey, isCurrent, force: force);
    } on Object catch (error, stackTrace) {
      _logTicketFailure('Push ticket registration failed', error, stackTrace);
    }
    if (!isCurrent()) return;
    switch (outcome) {
      case _TicketOutcome.unchanged || _TicketOutcome.republished:
        _ticketsPending.remove(pubkey);
      case _TicketOutcome.disabled:
        // The next readiness-driven drain asks again.
        _ticketsPending.add(pubkey);
      case _TicketOutcome.published:
        _ticketsPending.remove(pubkey);
        // Another device may have published from the same read at the same
        // time and dropped this one's changes. Read once more after the
        // debounce; an unchanged state ends there.
        if (!_ticketTimers.containsKey(pubkey)) {
          _scheduleTicketPublish(pubkey, attempt: 0);
        }
      case _TicketOutcome.failed:
        // A newer change already has its own publish scheduled.
        if (_ticketTimers.containsKey(pubkey)) {
          _scheduleTicketPublish(pubkey, attempt: attempt, force: force);
          return;
        }
        if (attempt < _dmTickets!.maxRetries) {
          _scheduleTicketPublish(pubkey, attempt: attempt + 1, force: force);
        } else {
          _ticketsPending.add(pubkey);
          Log.warning(
            'Push ticket registration for ${pubkeyForLogs(pubkey)} failed '
            '${attempt + 1} times; the next readiness drain tries again',
            name: 'NotificationPreferencesService',
            category: LogCategory.system,
          );
        }
    }
  }

  /// [_TicketOutcome.failed], with [why] in the log: a condition, never a
  /// hash.
  static _TicketOutcome _ticketFailed(String pubkey, String why) {
    Log.info(
      'Push ticket registration for ${pubkeyForLogs(pubkey)} did not go '
      'out: $why',
      name: 'NotificationPreferencesService',
      category: LogCategory.system,
    );
    return _TicketOutcome.failed;
  }

  // Shared by the points where a stored snapshot or its permission can expire.
  static _TicketOutcome _ticketWorkChanged(String pubkey) => _ticketFailed(
    pubkey,
    'its ticket state or registration eligibility changed',
  );

  /// Publishes the ticket state of [pubkey]. It takes the union of the
  /// published and local active hashes, minus the union of
  /// the revoked ones, which are published too, newest first and capped by
  /// [capPublishedTicketHashes]. A confirmed protected minor publishes an
  /// explicit empty active list.
  ///
  /// Fails closed: when the published state or the block list cannot be
  /// read, nothing is published. So does a relay that holds no ticket-bearing
  /// event once this device has published one: it lost them, and publishing
  /// from an empty base would drop every other device's ticket and every
  /// revocation. A confirmed protected minor is the exception and publishes
  /// a clear through [_publishTicketClear] instead: without the read when the
  /// active list is unreadable or missing, unless this run already
  /// delivered its restricted state, and after it when only its block list is
  /// unknown and the published state still lists active tickets.
  ///
  /// With DM alerts off only a new revocation, a protected-minor state or a
  /// forced publish after a consent publish goes out; the active set waits
  /// for alerts to come back on. A [force]d publish goes out even when
  /// unchanged, which keeps a ticket-bearing event near the newest end of the
  /// account's preference events.
  Future<_TicketOutcome> _deliverTickets(
    String pubkey,
    bool Function() isCurrent, {
    required _TicketForce force,
  }) async {
    final dmTickets = _dmTickets!;
    // The platform has no push registration to carry tickets.
    if (kIsWeb) return _TicketOutcome.unchanged;
    // Switched off, nothing new is registered. An account that already
    // has tickets registered still takes them back: a revocation, or a
    // protected minor's clear, is never held back by the switch.
    final registering = dmTickets.enabled();
    _ticketRegistrationEnabled = registering;
    final mayHavePublished =
        dmTickets.everPublished(pubkey) ||
        dmTickets.hasUnboundPublication(pubkey);
    final tracked = _localTicketStates[pubkey];
    if (tracked == null) return _TicketOutcome.unchanged;
    final consentRevision = dmTicketConsentRevision;
    final preferences = await loadPreferences();
    if (consentRevision != dmTicketConsentRevision) {
      return _ticketFailed(pubkey, 'its alert consent changed');
    }
    if (!isCurrent()) {
      return _ticketFailed(pubkey, 'the signed-in account changed');
    }
    final alertsOn = preferences.directMessagesEnabled && registering;
    bool eligibilityCurrent(bool restricted) =>
        isCurrent() &&
        consentRevision == dmTicketConsentRevision &&
        _pendingConsentWrite == null &&
        dmTickets.enabled() == registering &&
        _isTicketRestricted(pubkey) == restricted &&
        (registering && dmTicketConsentCurrent(pubkey)) == alertsOn;
    final forced =
        registering &&
        switch (force) {
          _TicketForce.none || _TicketForce.recentStart => false,
          _TicketForce.appStart => alertsOn,
          _TicketForce.afterConsent => alertsOn || mayHavePublished,
        };
    final delivered = _deliveredTicketStates[pubkey]?.state;
    final newRevocations =
        !(delivered?.revoked.containsAll(tracked.revoked) ??
            tracked.revoked.isEmpty);
    if (!alertsOn &&
        !tracked.restricted &&
        !newRevocations &&
        tracked.withheld.isEmpty &&
        !forced) {
      return registering ? _TicketOutcome.unchanged : _TicketOutcome.disabled;
    }
    if (force == _TicketForce.recentStart &&
        alertsOn &&
        !tracked.restricted &&
        tracked.revoked.isEmpty) {
      final local = await dmTickets.localState(pubkey);
      bool current() =>
          eligibilityCurrent(false) && (local?.isCurrent() ?? false);
      if (!current()) {
        return local == null
            ? _ticketFailed(pubkey, 'its local ticket state is not known yet')
            : _ticketWorkChanged(pubkey);
      }
      if (local!.withheld.isEmpty &&
          local.revoked.isEmpty &&
          tracked.withheld.isEmpty &&
          _sameSet(local.active, tracked.active) &&
          dmTickets.lastPublished(pubkey)?.state ==
              ticketDeliveryFingerprint(tracked)) {
        _deliveredTicketStates[pubkey] = (
          state: tracked,
          observed: tracked,
          isCurrent: current,
        );
        return _TicketOutcome.unchanged;
      }
    }
    final read = await dmTickets.readPublished(pubkey);
    if (!isCurrent()) {
      return _ticketFailed(pubkey, 'the signed-in account changed');
    }
    final restricted = _isTicketRestricted(pubkey);
    // A restriction-only signal can precede the history feed. If the verdict
    // cleared in the meantime, wait for real ticket state before registering.
    if (tracked.restricted && !restricted) return _TicketOutcome.unchanged;
    final readable =
        read != null &&
        (restricted ? read.activeFound : read.found || !mayHavePublished);
    if (!readable) {
      // An explicit restriction clear needs no read-back or local publish
      // history: another device may have registered tickets. It registers
      // nothing and leaves revocation hashes untouched.
      if (!restricted || delivered?.restricted == true) {
        return _ticketFailed(
          pubkey,
          read == null
              ? 'its published ticket state could not be read'
              : 'relay history lacks the required ticket fields',
        );
      }
      return _publishTicketClear(pubkey, isCurrent);
    }
    final published = read;
    // The switch belongs to a device, while registration belongs to the
    // account. A device that never published can still revoke another
    // device's tickets, but has nothing to change if none are registered.
    if (!registering && !mayHavePublished && !published.found) {
      return _TicketOutcome.disabled;
    }
    if (restricted && !published.revokedFound) {
      // A restricted account can clear active tickets independently of the
      // revocation list, which the push service may still hold.
      if (published.active.isEmpty) {
        _recordTicketClear(tracked, () => eligibilityCurrent(true));
        return _TicketOutcome.unchanged;
      }
      return _publishTicketClear(pubkey, isCurrent);
    }
    await dmTickets.absorbRevoked(pubkey, published.revokedAt);
    final local = await dmTickets.localState(pubkey);
    if (!isCurrent() || _isTicketRestricted(pubkey) != restricted) {
      return _ticketFailed(
        pubkey,
        'the signed-in account or its protected-minor status changed',
      );
    }
    if (local == null) {
      if (!restricted) {
        return _ticketFailed(pubkey, 'its local ticket state is not known yet');
      }
      if (published.active.isEmpty) {
        _recordTicketClear(tracked, () => eligibilityCurrent(true));
        return _TicketOutcome.unchanged;
      }
      return _publishTicketClear(pubkey, isCurrent);
    }
    bool workCurrent() => local.isCurrent() && eligibilityCurrent(restricted);
    if (!workCurrent()) return _ticketWorkChanged(pubkey);
    final capped = projectTicketRegistration(
      local: local,
      published: published,
      registerLocal: alertsOn,
      restricted: restricted,
    );
    if (capped.overflow > 0) {
      Log.warning(
        'Push ticket registration is over its cap: ${capped.overflow} '
        'active hashes left out',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
    }
    final active = {...capped.active};
    final revoked = {...capped.revoked};
    final covered = (
      owner: pubkey,
      active: active,
      revoked: revoked,
      withheld: local.withheld,
      restricted: restricted,
    );
    // When the local tickets were held back, the record must not match their
    // fingerprint: the next start has them to register.
    final coveredState = alertsOn || (registering && restricted)
        ? ticketDeliveryFingerprint(covered)
        : _revocationsOnlyState;
    // Compare each field with its latest published value. The push service
    // keeps omitted fields, and the union of older events can run past the cap.
    final matchesPublished =
        published.found &&
        _sameSet(active, published.active) &&
        _sameSet(revoked, published.latestRevoked);
    if (!forced &&
        (matchesPublished ||
            (!published.found && active.isEmpty && revoked.isEmpty))) {
      // Remember what the last publish now covers, so the next app start
      // need not read it back. Its time stands: nothing was published.
      final last = dmTickets.lastPublished(pubkey);
      if (!workCurrent()) return _ticketWorkChanged(pubkey);
      if (last != null) {
        await dmTickets.markPublished(pubkey, (
          at: last.at,
          state: coveredState,
        ));
      }
      if (!workCurrent()) return _ticketWorkChanged(pubkey);
      _deliveredTicketStates[pubkey] = (
        state: covered,
        observed: tracked,
        isCurrent: workCurrent,
      );
      return registering ? _TicketOutcome.unchanged : _TicketOutcome.disabled;
    }
    final sent = await _serializePublication(pubkey, () async {
      if (!workCurrent()) return false;
      final latest = await loadPreferences();
      if (!workCurrent()) return false;
      return dmTickets.publish(pubkey, latest, (
        active: active,
        revoked: revoked,
      ), workCurrent);
    });
    if (!sent) {
      return _ticketFailed(pubkey, 'it was not published and confirmed');
    }
    if (!workCurrent()) return _recordUncoveredPublication(pubkey);
    await dmTickets.markPublished(pubkey, (
      at: dmTickets.now(),
      state: coveredState,
    ));
    if (!workCurrent()) return _ticketWorkChanged(pubkey);
    _deliveredTicketStates[pubkey] = (
      state: covered,
      observed: tracked,
      isCurrent: workCurrent,
    );
    // What went out is what the relay already held, read a moment ago: no
    // other device's change could have been dropped, so nothing is read back.
    return matchesPublished
        ? _TicketOutcome.republished
        : _TicketOutcome.published;
  }

  // A relay ACK proves this destination received ticket fields even if it
  // arrived after our snapshot expired. Record no coverage for that state.
  Future<_TicketOutcome> _recordUncoveredPublication(String pubkey) async {
    final tickets = _dmTickets!;
    if (!tickets.everPublished(pubkey)) {
      await tickets.markPublished(pubkey, (
        at: tickets.now(),
        state: 'uncovered',
      ));
    }
    return _ticketWorkChanged(pubkey);
  }

  /// Publishes an empty active list for a protected minor while local or
  /// published ticket state is unavailable.
  ///
  /// The revoked list is left out: without the read-back this device knows
  /// only its own revocations, and a shorter list would replace the push
  /// service's longer one. An omitted key leaves it as it was.
  Future<_TicketOutcome> _publishTicketClear(
    String pubkey,
    bool Function() isCurrent,
  ) async {
    final dmTickets = _dmTickets!;
    final covered = _localTicketStates[pubkey];
    if (covered == null || !covered.restricted || !isCurrent()) {
      return _ticketFailed(
        pubkey,
        'its protected-minor clear no longer applies',
      );
    }
    final revision = dmTicketConsentRevision;
    bool clearCurrent() =>
        isCurrent() &&
        _isTicketRestricted(pubkey) &&
        revision == dmTicketConsentRevision &&
        _pendingConsentWrite == null;
    final sent = await _serializePublication(pubkey, () async {
      if (!clearCurrent()) return false;
      final latest = await loadPreferences();
      if (!clearCurrent()) return false;
      return dmTickets.publish(pubkey, latest, (
        active: <String>{},
        revoked: null,
      ), clearCurrent);
    });
    if (!sent) {
      return _ticketFailed(
        pubkey,
        'its protected-minor clear was not published and confirmed',
      );
    }
    if (!clearCurrent()) return _recordUncoveredPublication(pubkey);
    await dmTickets.markPublished(pubkey, (
      at: dmTickets.now(),
      state: 'restriction-clear',
    ));
    if (!clearCurrent()) return _ticketWorkChanged(pubkey);
    _recordTicketClear(covered, clearCurrent);
    return _TicketOutcome.published;
  }

  // A clear covers only the empty active list, never local revocations that
  // its payload omits. Remember the input separately to avoid duplicate reads.
  void _recordTicketClear(DmTicketHashes observed, bool Function() isCurrent) {
    _deliveredTicketStates[observed.owner] = (
      state: (
        owner: observed.owner,
        active: <String>{},
        revoked: <String>{},
        withheld: observed.withheld,
        restricted: true,
      ),
      observed: observed,
      isCurrent: isCurrent,
    );
  }

  /// Runs [publish] after any publication already running for [pubkey], so
  /// kind-3083 events stay ordered. Every publication goes through here: the
  /// dirty outbox drain and the push-ticket republish alike.
  Future<T> _serializePublication<T>(
    String pubkey,
    Future<T> Function() publish,
  ) {
    final previous = _publications[pubkey];
    final result = () async {
      await previous;
      return publish();
    }();
    final settled = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    _publications[pubkey] = settled;
    unawaited(
      settled.then((_) {
        if (identical(_publications[pubkey], settled)) {
          unawaited(_publications.remove(pubkey));
        }
      }),
    );
    return result;
  }

  final AccountPreferenceStore? _accountPreferences;
  StreamSubscription<void>? _accountSubscription;
  Stream<void>? get changes => _accountPreferences?.changes;

  final _preferenceChanges = StreamController<void>.broadcast();

  /// Fires whenever the preferences may have changed: a write through this
  /// service, on the account store or the legacy one, or a change the account
  /// store reports from elsewhere. Never `null`, unlike [changes], which has
  /// nothing to report while preferences are kept in the legacy store.
  Stream<void> get preferenceChanges => _preferenceChanges.stream;

  void _notifyPreferenceChanged() {
    if (!_preferenceChanges.isClosed) _preferenceChanges.add(null);
  }

  Future<void>? _pendingConsentWrite;
  AccountPreferenceWriteLease? _consentBinding;
  String? _consentOwner;
  bool _consentEnabled = false;
  int _consentRevision = 0;

  void _refreshTicketConsent() {
    final account = _accountPreferences;
    final owner = _currentPubkey()?.toLowerCase();
    final rebound = _consentBinding != null && !_consentBinding!.isCurrent;
    if (rebound || owner != _consentOwner) {
      _pendingConsentWrite = null;
      _consentBinding = account?.captureWrite();
      _consentOwner = owner;
      ++_consentRevision;
    }
    final enabled =
        !_disposed &&
        (_consentBinding?.isCurrent ?? false) &&
        owner != null &&
        account?.boundPubkey?.toLowerCase() == owner &&
        account?.read('notifications/directMessagesEnabled') == true;
    if (enabled != _consentEnabled) {
      _consentEnabled = enabled;
      ++_consentRevision;
    }
  }

  /// Invalidates ticket work issued before an account rebind or a DM consent edit.
  int get dmTicketConsentRevision {
    _refreshTicketConsent();
    return _consentRevision;
  }

  /// Only the current account's settled opt-in authorizes private push tickets.
  bool dmTicketConsentCurrent(String owner) {
    _refreshTicketConsent();
    return _consentEnabled &&
        _consentOwner == owner.toLowerCase() &&
        _pendingConsentWrite == null;
  }

  Future<void> _duringConsentWrite(Future<void> Function() write) async {
    _refreshTicketConsent();
    final owner = _consentOwner;
    final binding = _consentBinding;
    final previous = _pendingConsentWrite;
    final settled = Completer<void>();
    _pendingConsentWrite = settled.future;
    ++_consentRevision;
    try {
      // Preserve tap order even if the account store suspends the older write.
      if (previous != null) await previous;
      binding?.ensureCurrent();
      if (_disposed || owner != _currentPubkey()?.toLowerCase()) return;
      await write();
    } finally {
      settled.complete();
      if (identical(_pendingConsentWrite, settled.future)) {
        _pendingConsentWrite = null;
      }
      _refreshTicketConsent();
    }
  }

  int _generation = 0;
  int _refreshRequest = 0;
  String? _lastAccountPubkey;
  bool _disposed = false;
  NotificationPreferences? _lastAccountPreferences;
  Future<void>? _migration;
  AccountPreferenceWriteLease? _migrationOwner;
  int _localMutations = 0;
  bool _refreshPending = false;
  Future<void> _legacyPreferenceWrites = Future.value();
  final _publications = <String, Future<void>>{};
  final _deliveryIntents = <String, _PreferenceDeliveryIntent>{};

  /// The account binding whose choices may go out unread, because a change to
  /// them waited [accountReadGrace].
  ({String owner, AccountPreferenceWriteLease lease})? _released;
  ({String owner, Timer timer})? _heldChange;

  /// Whether the user made that change. Otherwise it is a protected minor's
  /// summarized delivery, which only goes out while the account has the status.
  bool _isChoice = false;

  /// The account whose choices did not go out, and how often its relay had
  /// answered by then.
  ({String owner, int reads})? _unsent;

  /// The account binding whose signer could not decrypt the published choices.
  AccountPreferenceWriteLease? _undecryptable;

  /// The account binding whose published choices are being read.
  AccountPreferenceWriteLease? _importing;
  ({String owner, Duration pause, Timer timer})? _importRetry;

  /// Whether this device may send the account's choices. The push service
  /// replaces them all, so sending them unread could reset what others chose.
  bool get _maySend {
    final account = _accountPreferences;
    if (account == null) return true;
    final owner = _currentPubkey();
    if (owner == null || (account.isBound && account.boundPubkey != owner)) {
      return false;
    }
    final released = _released;
    return (released != null &&
            released.owner == owner &&
            released.lease.isCurrent &&
            (_isChoice || _isProtectedMinor())) ||
        (account.hasReadAccount &&
            (_fetchPublishedPreferences == null ||
                !account.needsPublishedNotificationImport));
  }

  /// Brings the choices an account published before it synced them into the
  /// account. A signer that could not decrypt them gets one more try at most,
  /// for a changed setting, because asking can prompt its user.
  Future<void> _importPublishedChoices() async {
    final account = _accountPreferences;
    final fetch = _fetchPublishedPreferences;
    final pubkey = _currentPubkey();
    if (account == null ||
        fetch == null ||
        pubkey == null ||
        account.boundPubkey != pubkey ||
        !account.needsPublishedNotificationImport ||
        (_importing?.isCurrent ?? false) ||
        (_undecryptable?.isCurrent ?? false)) {
      return;
    }
    final binding = _importing = account.captureWrite();
    try {
      final answer = fetch(pubkey);
      if (answer == null) return;
      final published = await answer;
      if (!binding.isCurrent) return;
      if (published == null) {
        _retryImport(pubkey);
        return;
      }
      await account.importPublishedNotifications(_accountChoices(published));
    } on Object catch (error) {
      if (error is FormatException) _undecryptable = binding;
      Log.warning(
        'Unable to import published push preferences: ${error.runtimeType}',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
    } finally {
      if (identical(_importing, binding)) _importing = null;
    }
  }

  /// Asks a relay that did not answer again, after pauses that double up to
  /// [maxImportPause].
  void _retryImport(String owner) {
    final last = _importRetry?.owner == owner ? _importRetry : null;
    if (_disposed || (last?.timer.isActive ?? false)) return;
    _importRetry?.timer.cancel();
    final doubled = last == null ? const Duration(seconds: 1) : last.pause * 2;
    final pause = doubled < maxImportPause ? doubled : maxImportPause;
    _importRetry = (
      owner: owner,
      pause: pause,
      timer: Timer(pause, () => unawaited(_importPublishedChoices())),
    );
  }

  /// The choices among [preferences] an account takes over: those that differ
  /// from the defaults, except consent to direct messages.
  static Map<String, Object?> _accountChoices(
    NotificationPreferences preferences,
  ) {
    final defaults = const NotificationPreferences().toJson();
    return {
      for (final MapEntry(:key, :value) in preferences.toJson().entries)
        if (key != NotificationPreference.directMessagesEnabled.name &&
            value != defaults[key])
          'notifications/$key': value,
    };
  }

  /// Sends a change once the account's read had [accountReadGrace] to bring the
  /// other choices. With [isChoice], a signer that could not decrypt older ones
  /// gets one more try, because the change would reset them.
  void _holdChange(String owner, {required bool isChoice}) {
    final isWaiting = _heldChange?.owner == owner;
    if (isWaiting && _isChoice) return;
    _isChoice = isChoice;
    if (isChoice) {
      _undecryptable = null;
      unawaited(_importPublishedChoices());
    }
    if (isWaiting) return;
    _released = null;
    _heldChange?.timer.cancel();
    _heldChange = (
      owner: owner,
      timer: Timer(accountReadGrace, () {
        _heldChange = null;
        if (!_isChoice && !_isProtectedMinor()) return;
        final account = _accountPreferences;
        final isGone =
            account != null && account.isBound && account.boundPubkey != owner;
        if (_maySend || isGone || owner != _currentPubkey()) return;
        Log.info(
          'Sending push preferences before the account was read',
          name: 'NotificationPreferencesService',
          category: LogCategory.system,
        );
        _released = (owner: owner, lease: account!.captureWrite());
        _accountChanged();
      }),
    );
  }

  Future<void> _markDirty(
    String pubkey,
    NotificationPreferences preferences,
  ) async {
    final isProtectedMinor = _isProtectedMinor();
    final previous = _deliveryIntents[pubkey];
    if (previous == null ||
        !previous.isCurrent ||
        previous.preferences != preferences ||
        (previous.deliveredAsProtectedMinor != null &&
            previous.deliveredAsProtectedMinor != isProtectedMinor)) {
      // Hive can swallow a failed write or roll back to an older dirty value.
      // Retain the explicit intent before issuing that write, including retries.
      _deliveryIntents[pubkey] = _PreferenceDeliveryIntent(
        preferences,
        _accountPreferences?.captureWrite(),
      );
    }
    final intent = _deliveryIntents[pubkey]!;
    intent.persisted = await _store.markDirty(pubkey, preferences);
  }

  void _accountChanged() {
    if (_disposed) return;
    if (_localMutations != 0) {
      _refreshPending = true;
      return;
    }
    _refreshPending = false;
    unawaited(
      _refreshAccount().catchError((Object error, StackTrace stack) {
        Log.warning(
          'Unable to refresh account notification preferences',
          name: 'NotificationPreferencesService',
          category: LogCategory.system,
        );
      }),
    );
  }

  Future<void> _refreshAccount() async {
    final pubkey = _currentPubkey();
    final request = ++_refreshRequest;
    // Asked before the choices load: a read that answers meanwhile brings its
    // own refresh.
    final maySend = _maySend;
    final preferences = await loadPreferences();
    if (_disposed || request != _refreshRequest || pubkey != _currentPubkey()) {
      return;
    }
    if (!maySend) return;
    final isUnchanged =
        preferences == _lastAccountPreferences && pubkey == _lastAccountPubkey;
    if (isUnchanged && !_mayRepeat(pubkey)) return;
    _unsent = null;
    final generation = ++_generation;
    _lastAccountPreferences = preferences;
    _lastAccountPubkey = pubkey;
    // Apply received choices to this device's push registration. This does not
    // write account state and therefore cannot echo the incoming event.
    if (pubkey == null) return;
    await _markDirty(pubkey, preferences);
    if (_disposed || generation != _generation || pubkey != _currentPubkey()) {
      return;
    }
    final outcome = await _publishAndClearDirtyPreferences(
      pubkey,
      explicit: true,
    );
    if (outcome == NotificationPreferencesSyncOutcome.stillDirty) {
      _onUnsent(pubkey, repeat: !isUnchanged && generation == _generation);
    }
  }

  /// Whether the relay answered again since the choices of [pubkey] did not go
  /// out.
  bool _mayRepeat(String? pubkey) => switch (_unsent) {
    (:final owner, :final reads) =>
      owner == pubkey && (_accountPreferences?.accountReads ?? 0) > reads,
    null => false,
  };

  /// Hands choices that did not go out to the retry of the app. With [repeat]
  /// they also go out once more when the relay answers again. Only once,
  /// because each try can prompt the user of a remote signer.
  void _onUnsent(String pubkey, {required bool repeat}) {
    if (_disposed) return;
    final account = _accountPreferences;
    if (repeat && account != null) {
      _unsent = (owner: pubkey, reads: account.accountReads);
    }
    _onStillDirty?.call(pubkey);
  }

  void dispose() {
    _disposed = true;
    _deliveryIntents.clear();
    ++_generation;
    ++_refreshRequest;
    unawaited(_accountSubscription?.cancel());
    unawaited(_ticketSubscription?.cancel());
    unawaited(_preferenceChanges.close());
    for (final timer in _ticketTimers.values) {
      timer.cancel();
    }
    _ticketTimers.clear();
    _ticketForce.clear();
    _ticketsPending.clear();
    _heldChange?.timer.cancel();
    _importRetry?.timer.cancel();
  }

  final NotificationPreferencesStore _store;
  final String? Function() _currentPubkey;
  final Future<bool> Function(String pubkey, NotificationPreferences prefs)
  _publishPreferences;

  /// Reads the choices an account published before it synced them: the defaults
  /// when it published none, `null` when the relay did not answer. Throws when
  /// they could not be decrypted. Returns no future while the app has no push
  /// service, because then nothing could be sent either.
  final Future<NotificationPreferences?>? Function(String pubkey)?
  _fetchPublishedPreferences;
  final void Function(String pubkey)? _onStillDirty;

  /// Reads the active account after migration, including if it changed while
  /// Hive was opening. Stale reads cancel migration without failing UI refreshes;
  /// mutations retain their own initiating-account lease.
  Future<NotificationPreferences> loadPreferences() async {
    final account = _accountPreferences;
    if (account == null || !account.isBound) {
      // The legacy cache is shared by every account on this installation.
      // It can never grant consent to private-message notifications.
      return (await _store.loadPreferences()).copyWith(
        directMessagesEnabled: false,
      );
    }
    final write = account.captureWrite();
    if (!(_migrationOwner?.isCurrent ?? false)) {
      _migration = null;
      _migrationOwner = write;
    }
    if (_store case final HiveNotificationPreferencesStore legacyStore) {
      await (_migration ??= () async {
        NotificationPreferences? legacy;
        try {
          legacy = await legacyStore.loadExplicitPreferences();
        } on Object {
          // A missing/corrupt legacy cache cannot replace account state.
        }
        if (!_disposed && write.isCurrent) {
          // Seeding captures the fixed repository synchronously and cancels its
          // projection on a switch. Reads do not need mutation-lease errors.
          await account.seedLegacyNotificationPreferences(
            legacy == null ? const {} : _accountChoices(legacy),
          );
        }
      }());
    }
    final owner = _currentPubkey();
    final ownsConsent = owner != null && account.boundPubkey == owner;
    return NotificationPreferences.fromJson({
      for (final field in AccountPreferenceRegistry.notificationFields)
        if (field != NotificationPreference.directMessagesEnabled.name ||
            ownsConsent)
          field: account.read('notifications/$field'),
    });
  }

  /// Replaces the complete preferences, as used by an explicit reset.
  Future<void> updatePreferences(NotificationPreferences prefs) =>
      _duringConsentWrite(
        () => _updatePreferences(prefs.toJson(), replaceAll: true),
      ).whenComplete(_notifyPreferenceChanged);

  /// Records one choice without replacing other, possibly newer, fields.
  Future<void> updatePreference(
    NotificationPreference preference,
    bool enabled,
  ) {
    Future<void> write() =>
        _updatePreferences({preference.name: enabled}, replaceAll: false);
    return (preference == NotificationPreference.directMessagesEnabled
            ? _duringConsentWrite(write)
            : write())
        .whenComplete(_notifyPreferenceChanged);
  }

  Future<void> _updatePreferences(
    Map<String, dynamic> requested, {
    required bool replaceAll,
  }) async {
    final account = _accountPreferences;
    final write = account?.captureWrite();
    final owner = _currentPubkey();
    // A shared legacy preference has no evidence of who opted in. An account
    // swap also invalidates a tap that belonged to the previous settings page.
    if (requested.containsKey(
      NotificationPreference.directMessagesEnabled.name,
    )) {
      final boundOwner = account?.boundPubkey;
      if (boundOwner != null && boundOwner != owner) return;
      if (boundOwner == null &&
          requested[NotificationPreference.directMessagesEnabled.name] ==
              true) {
        return;
      }
    }
    if (account != null && account.isBound) {
      ++_localMutations;
      final generation = ++_generation;
      ++_refreshRequest;
      try {
        final previous = (await loadPreferences()).toJson();
        await write!.writeValues({
          for (final entry in requested.entries)
            if (!replaceAll || previous[entry.key] != entry.value)
              'notifications/${entry.key}': entry.value,
        });
        if (_disposed || owner != _currentPubkey()) return;
        final maySend = _maySend;
        final effective = await loadPreferences();
        write.ensureCurrent();
        if (_disposed || owner != _currentPubkey()) return;
        if (!maySend && owner != null) {
          return _holdChange(owner, isChoice: true);
        }
        // A wait that still runs belongs to an earlier change.
        _isChoice |= _heldChange == null;
        _lastAccountPreferences = effective;
        _lastAccountPubkey = owner;
        if (owner != null) {
          await _markDirty(owner, effective);
          if (generation != _generation) {
            // A later local mutation may already have published. The held
            // dirty write must be replaced by the latest account snapshot.
            _lastAccountPreferences = null;
            _refreshPending = true;
          } else if (!_disposed && owner == _currentPubkey()) {
            unawaited(
              _publishAndClearDirtyPreferences(owner, explicit: true)
                  .then((outcome) {
                    if (outcome ==
                        NotificationPreferencesSyncOutcome.stillDirty) {
                      _onUnsent(owner, repeat: generation == _generation);
                    }
                  })
                  .catchError((Object error, StackTrace stack) {
                    _onUnsent(owner, repeat: generation == _generation);
                  }),
            );
          }
        }
      } finally {
        --_localMutations;
        if (_localMutations == 0 && _refreshPending) _accountChanged();
      }
      return;
    }
    final prefs = await _saveLegacyPreferences(
      requested,
      replaceAll: replaceAll,
      write: write,
    );
    write?.ensureCurrent();
    if (_disposed || owner == null || owner != _currentPubkey()) return;
    if (!_maySend) return _holdChange(owner, isChoice: true);
    _isChoice = true;
    await _markDirty(owner, prefs);
    write?.ensureCurrent();
    if (_disposed || owner != _currentPubkey()) return;
    final outcome = await _publishAndClearDirtyPreferences(
      owner,
      explicit: true,
    );
    if (outcome == NotificationPreferencesSyncOutcome.stillDirty) {
      _onStillDirty?.call(owner);
    }
  }

  /// Serializes legacy read-modify-save operations, retaining each field intent.
  Future<NotificationPreferences> _saveLegacyPreferences(
    Map<String, dynamic> requested, {
    required bool replaceAll,
    required AccountPreferenceWriteLease? write,
  }) {
    final saved = _legacyPreferenceWrites.then((_) async {
      write?.ensureCurrent();
      final prefs = NotificationPreferences.fromJson({
        if (!replaceAll) ...(await _store.loadPreferences()).toJson(),
        ...requested,
        'directMessagesEnabled': false,
      });
      write?.ensureCurrent();
      await _store.savePreferences(prefs);
      write?.ensureCurrent();
      return prefs;
    });
    // A rejected write must not block the next explicit choice.
    _legacyPreferenceWrites = saved.then<void>((_) {}, onError: (Object _) {});
    return saved;
  }

  Future<void> resetToDefaults() => _duringConsentWrite(() async {
    final write = _accountPreferences?.captureWrite();
    if (_accountPreferences?.isBound ?? false) {
      await write!.writeValues({
        for (final field in AccountPreferenceRegistry.notificationFields)
          'notifications/$field': null,
      });
    }
    write?.ensureCurrent();
    await _updatePreferences(
      const NotificationPreferences().toJson(),
      replaceAll: true,
    );
    write?.ensureCurrent();
  }).whenComplete(_notifyPreferenceChanged);

  /// Schema version of the kind list [NotificationPreferences.toKindsList]
  /// currently emits.
  ///
  /// Bump this whenever a kind is added or removed, so already-installed
  /// clients republish instead of leaving the push service acting on a kind
  /// list that predates the change.
  ///
  /// * 1 — added kind 34236 (new-post / "bell" notifications).
  /// * 2 — added kind 1059 for accounts that explicitly enable DM alerts.
  static const int publishedKindsSchemaVersion = 2;

  /// What [NotificationPreferencesStore.savePublishedSchemaVersion] records
  /// for an account published now. A protected minor always publishes
  /// summarized delivery, so its version is negative: a status change makes
  /// the last publish outdated, and no other account publishes again.
  static int _schemaVersionFor({required bool isProtectedMinor}) =>
      isProtectedMinor
      ? -publishedKindsSchemaVersion
      : publishedKindsSchemaVersion;

  /// Marks preferences dirty when the last published kind list predates
  /// [publishedKindsSchemaVersion], or went out under another protected-minor
  /// status.
  ///
  /// Without this, an upgrading user's stored preferences read back with
  /// new flags enabled locally while the push service still holds the old
  /// kind list — the settings screen shows a notification type switched on
  /// that the service is filtering out, and nothing ever republishes because
  /// only an explicit user edit marks dirty.
  ///
  /// Marking dirty rather than publishing directly reuses the caller's
  /// readiness gating and retry handling.
  ///
  /// Returns false while the account's choices are unknown: the refresh that
  /// brings them publishes anyway. A protected minor's summarized delivery
  /// waits for them no longer than a changed setting does.
  Future<bool> markDirtyIfSchemaOutdated(String pubkey) async {
    final isProtectedMinor = _isProtectedMinor();
    if (_disposed || (!_maySend && !isProtectedMinor)) return false;
    final write = _accountPreferences?.captureWrite();
    final expected = _schemaVersionFor(isProtectedMinor: isProtectedMinor);
    final published = await _store.loadPublishedSchemaVersion(pubkey);
    if (published == expected) return false;
    if (!_maySend) {
      final isSummarized = published != null && published < 0;
      if (!_disposed && !isSummarized && pubkey == _currentPubkey()) {
        _holdChange(pubkey, isChoice: false);
      }
      return false;
    }

    // A pending edit is already queued to publish and will record the marker
    // on success. Overwriting it here would discard the user's change in
    // favour of the last-saved snapshot.
    if (await _store.loadDirty(pubkey) != null) return false;

    final preferences = await loadPreferences();
    write?.ensureCurrent();
    await _markDirty(pubkey, preferences);
    write?.ensureCurrent();
    return true;
  }

  /// Publishes again when the signed-in account's protected-minor status no
  /// longer matches what it last published. Never throws: what does not go
  /// out here is left to the next readiness-driven drain.
  Future<void> protectedMinorStatusChanged() async {
    final pubkey = _currentPubkey();
    if (pubkey == null) return;
    try {
      // A publish already running may carry the old status. Let it record
      // that first.
      await _publications[pubkey];
      if (_disposed || pubkey != _currentPubkey()) return;
      await markDirtyIfSchemaOutdated(pubkey);
      final outcome = await _publishAndClearDirtyPreferences(pubkey);
      if (!_disposed &&
          outcome == NotificationPreferencesSyncOutcome.stillDirty) {
        _onStillDirty?.call(pubkey);
      }
    } on Object catch (error) {
      // Switching accounts midway ends here too.
      Log.warning(
        'Could not republish push preferences: ${error.runtimeType}',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
    }
  }

  Future<NotificationPreferencesSyncOutcome> syncDirtyPreferencesForPubkey(
    String pubkey,
  ) {
    if (_ticketsPending.remove(pubkey)) {
      _scheduleTicketPublish(pubkey, attempt: 0);
    }
    return _publishAndClearDirtyPreferences(pubkey);
  }

  Future<NotificationPreferencesSyncOutcome> _publishAndClearDirtyPreferences(
    String pubkey, {
    bool explicit = false,
  }) {
    if (!_maySend) {
      Log.info(
        'Push preferences wait for the choices of the account',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
      // The refresh after the read has to send even if it finds nothing new.
      _lastAccountPreferences = null;
      unawaited(_importPublishedChoices());
      return Future.value(NotificationPreferencesSyncOutcome.awaitingAccount);
    }
    final previous = _publications[pubkey];
    final issued = explicit && previous == null
        ? _deliveryIntents[pubkey]
        : null;
    final owner = _accountPreferences?.captureWrite();
    bool isCurrent() =>
        !_disposed && _currentPubkey() == pubkey && (owner?.isCurrent ?? true);
    return _serializePublication(pubkey, () async {
      if (!isCurrent()) return NotificationPreferencesSyncOutcome.stillDirty;
      // Encryption, signing and acknowledgment stay ordered. Successful dirty
      // persistence can coalesce newer stored choices; failed persistence cannot.
      final read = await _store.readDirty(pubkey);
      if (!isCurrent()) return NotificationPreferencesSyncOutcome.stillDirty;
      final dirty = read.preferences;
      var intent = issued ?? _deliveryIntents[pubkey];
      if (intent != null && !intent.isCurrent) {
        _deliveryIntents.remove(pubkey);
        intent = null;
      }
      if (issued == null &&
          intent?.persisted == true &&
          read.succeeded &&
          dirty != null &&
          dirty != intent!.preferences) {
        // A newer successfully stored snapshot supersedes this delivery.
        intent = null;
      }
      final isProtectedMinor = _isProtectedMinor();
      if (!read.succeeded &&
          intent?.isDeliveredFor(isProtectedMinor: isProtectedMinor) == true) {
        // Delivery already succeeded for the current protected-minor status.
        // Do not overwrite an unread newer outbox value just to retry cleanup;
        // wait for a readable snapshot.
        return NotificationPreferencesSyncOutcome.stillDirty;
      }
      final latest = intent?.preferences ?? dirty;
      if (latest == null) {
        return read.succeeded
            ? NotificationPreferencesSyncOutcome.nothingToDrain
            : NotificationPreferencesSyncOutcome.stillDirty;
      }
      if (intent?.isDeliveredFor(isProtectedMinor: isProtectedMinor) == true &&
          read.succeeded &&
          dirty == null) {
        if (identical(_deliveryIntents[pubkey], intent)) {
          _deliveryIntents.remove(pubkey);
        }
        return NotificationPreferencesSyncOutcome.nothingToDrain;
      }
      if (intent != null &&
          identical(_deliveryIntents[pubkey], intent) &&
          (!intent.persisted || (read.succeeded && dirty == null))) {
        intent.persisted = await _store.markDirty(pubkey, latest);
        if (!isCurrent()) return NotificationPreferencesSyncOutcome.stillDirty;
      }
      if (!_maySend) return _publishAndClearDirtyPreferences(pubkey);
      return _publishSnapshot(pubkey, latest, isCurrent, intent);
    });
  }

  Future<NotificationPreferencesSyncOutcome> _publishSnapshot(
    String pubkey,
    NotificationPreferences preferences,
    bool Function() isCurrent,
    _PreferenceDeliveryIntent? intent,
  ) async {
    final isProtectedMinor = _isProtectedMinor();
    if (!(intent?.isDeliveredFor(isProtectedMinor: isProtectedMinor) ??
        false)) {
      // Applied here, where every publish that carries a delivery mode goes
      // through, and never stored: the account's own choice comes back when
      // the mark is removed.
      final published = await _publishPreferences(
        pubkey,
        isProtectedMinor
            ? preferences.copyWith(summarizedDeliveryEnabled: true)
            : preferences,
      );
      if (!published || !isCurrent()) {
        return NotificationPreferencesSyncOutcome.stillDirty;
      }
      _unsent = null;
      // Consent publishes carry no ticket fields, so follow each with a ticket
      // publish, even an unchanged one: a reader pages back to the newest
      // ticket-bearing event, and this keeps it close. It also registers the
      // tickets again after alerts come back on.
      _scheduleTicketPublish(
        pubkey,
        attempt: 0,
        force: _TicketForce.afterConsent,
      );
      // A cleanup/read failure must not repeat an already accepted delivery
      // for the same protected-minor status, including an equal explicit
      // choice queued while this delivery ran.
      if (intent != null) {
        intent.deliveredAsProtectedMinor = isProtectedMinor;
      }
      final current = _deliveryIntents[pubkey];
      if (current != null &&
          current.isCurrent &&
          current.preferences == preferences) {
        current.deliveredAsProtectedMinor = isProtectedMinor;
      }

      // Recorded only after the publish lands, so a failed publish leaves the
      // marker behind and the next readiness pass retries.
      await _store.savePublishedSchemaVersion(
        pubkey,
        _schemaVersionFor(isProtectedMinor: isProtectedMinor),
      );
    }

    await _store.clearDirtyIfMatches(pubkey, preferences);
    final read = await _store.readDirty(pubkey);
    if (!read.succeeded || read.preferences != null) {
      return NotificationPreferencesSyncOutcome.stillDirty;
    }
    final current = _deliveryIntents[pubkey];
    if (current?.isDeliveredFor(isProtectedMinor: _isProtectedMinor()) ==
        true) {
      _deliveryIntents.remove(pubkey);
    }
    return NotificationPreferencesSyncOutcome.publishedAndCleared;
  }
}
