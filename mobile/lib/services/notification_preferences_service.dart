// ABOUTME: Persists push notification preferences and syncs them to the push service
// ABOUTME: Keeps storage and remote update logic out of the settings UI

import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'package:hive_ce/hive.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/constants/hive_box_names.dart';
import 'package:openvine/models/notification_preferences.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/services/hive_box_opener.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

typedef NotificationPreferencesDirtyRead = ({
  NotificationPreferences? preferences,
  bool succeeded,
});

abstract interface class NotificationPreferencesStore {
  Future<NotificationPreferences> loadPreferences();
  Future<void> savePreferences(NotificationPreferences preferences);

  /// Drops the cached preferences shared by every account on this device.
  ///
  /// Unlike the `_dirty_<pubkey>` and `_schema_<pubkey>` entries beside it,
  /// this one carries no pubkey, so it is the departing account's choices
  /// until something clears it (#8314).
  Future<void> clearPreferences();

  /// Reports whether the dirty snapshot was persisted, without throwing for I/O.
  Future<bool> markDirty(
    String pubkey,
    NotificationPreferences preferences,
  );
  Future<NotificationPreferences?> loadDirty(String pubkey);

  /// Distinguishes a readable empty outbox from a failed read.
  Future<NotificationPreferencesDirtyRead> readDirty(String pubkey);
  Future<void> clearDirty(String pubkey);
  Future<void> clearDirtyIfMatches(
    String pubkey,
    NotificationPreferences preferences,
  );

  /// Schema version of the kinds list last published for [pubkey], or `null`
  /// when nothing has been published since the marker was introduced.
  Future<int?> loadPublishedSchemaVersion(String pubkey);

  Future<void> savePublishedSchemaVersion(String pubkey, int version);
}

class HiveNotificationPreferencesStore implements NotificationPreferencesStore {
  const HiveNotificationPreferencesStore({
    required Future<Box<dynamic>> Function() openBox,
    Future<Box<dynamic>> Function()? openDirtyBox,
  }) : _openBox = openBox,
       _openDirtyBox =
           openDirtyBox ?? HiveNotificationPreferencesStore.openDirtyBox;

  final Future<Box<dynamic>> Function() _openBox;
  final Future<Box<dynamic>> Function() _openDirtyBox;

  static const String _boxName = HiveBoxNames.notifications;
  static const String _dirtyBoxName =
      HiveBoxNames.pushNotificationPreferencesDirty;
  static const _prefsKey = 'push_preferences';
  static const _dirtyPrefix = 'push_preferences_dirty_';
  static const _schemaVersionPrefix = 'push_preferences_schema_';
  static const _createdAtPrefix = 'push_preferences_created_at_';

  Future<NotificationPreferences?> loadExplicitPreferences() async {
    final box = await _openBox();
    final stored = box.get(_prefsKey);
    if (stored is! String) return null;
    final decoded = jsonDecode(stored);
    if (decoded is! Map<String, dynamic>) return null;
    return NotificationPreferences.fromJson(decoded);
  }

  @override
  Future<NotificationPreferences> loadPreferences() async {
    try {
      final box = await _openBox();
      final stored = box.get(_prefsKey) as String?;
      if (stored == null) {
        return const NotificationPreferences();
      }

      final json = jsonDecode(stored) as Map<String, dynamic>;
      return NotificationPreferences.fromJson(json);
    } on FormatException catch (error) {
      Log.warning(
        'Failed to decode push notification preferences: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
      return const NotificationPreferences();
    } on Object catch (error) {
      Log.warning(
        'Failed to load push notification preferences from Hive: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
      return const NotificationPreferences();
    }
  }

  @override
  Future<void> savePreferences(NotificationPreferences preferences) async {
    try {
      final box = await _openBox();
      await box.put(_prefsKey, jsonEncode(preferences.toJson()));
    } on Object catch (error) {
      Log.warning(
        'Failed to persist push notification preferences: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
    }
  }

  @override
  Future<void> clearPreferences() async {
    try {
      final box = await _openBox();
      await box.delete(_prefsKey);
    } on Object catch (error) {
      Log.warning(
        'Failed to clear push notification preferences: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
      rethrow;
    }
  }

  @override
  Future<bool> markDirty(
    String pubkey,
    NotificationPreferences preferences,
  ) async {
    try {
      final box = await _openDirtyBox();
      await box.put(_dirtyKey(pubkey), jsonEncode(preferences.toJson()));
      return true;
    } on Object catch (error) {
      Log.warning(
        'Failed to mark push notification preferences dirty: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
      return false;
    }
  }

  @override
  Future<NotificationPreferences?> loadDirty(String pubkey) async =>
      (await readDirty(pubkey)).preferences;

  @override
  Future<NotificationPreferencesDirtyRead> readDirty(String pubkey) async {
    try {
      final box = await _openDirtyBox();
      final stored = box.get(_dirtyKey(pubkey)) as String?;
      if (stored == null) return (preferences: null, succeeded: true);

      final json = jsonDecode(stored) as Map<String, dynamic>;
      return (
        preferences: NotificationPreferences.fromJson(json),
        succeeded: true,
      );
    } on Object catch (error) {
      Log.warning(
        'Failed to load dirty push notification preferences: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
      return (preferences: null, succeeded: false);
    }
  }

  @override
  Future<void> clearDirty(String pubkey) async {
    try {
      final box = await _openDirtyBox();
      await box.delete(_dirtyKey(pubkey));
    } on Object catch (error) {
      Log.warning(
        'Failed to clear dirty push notification preferences: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
    }
  }

  @override
  Future<void> clearDirtyIfMatches(
    String pubkey,
    NotificationPreferences preferences,
  ) async {
    try {
      final box = await _openDirtyBox();
      final stored = box.get(_dirtyKey(pubkey)) as String?;
      if (stored == null) return;

      final json = jsonDecode(stored) as Map<String, dynamic>;
      final currentPreferences = NotificationPreferences.fromJson(json);
      if (currentPreferences == preferences) {
        await box.delete(_dirtyKey(pubkey));
      }
    } on Object catch (error) {
      Log.warning(
        'Failed to conditionally clear dirty push notification preferences: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
    }
  }

  @override
  Future<int?> loadPublishedSchemaVersion(String pubkey) async {
    try {
      final box = await _openDirtyBox();
      return box.get(_schemaVersionKey(pubkey)) as int?;
    } on Object catch (error) {
      Log.warning(
        'Failed to load published preferences schema version: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
      return null;
    }
  }

  @override
  Future<void> savePublishedSchemaVersion(String pubkey, int version) async {
    try {
      final box = await _openDirtyBox();
      await box.put(_schemaVersionKey(pubkey), version);
    } on Object catch (error) {
      Log.warning(
        'Failed to persist published preferences schema version: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
    }
  }

  /// Highest kind-3083 `created_at` previously signed and handed to a relay
  /// for [pubkey], or `null` when none has been recorded yet.
  Future<int?> loadLastPublishedCreatedAt(String pubkey) async {
    try {
      final box = await _openDirtyBox();
      return box.get(_createdAtKey(pubkey)) as int?;
    } on Object catch (error) {
      Log.warning(
        'Failed to load published preferences timestamp: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
      return null;
    }
  }

  Future<void> saveLastPublishedCreatedAt(String pubkey, int createdAt) async {
    try {
      final box = await _openDirtyBox();
      await box.put(_createdAtKey(pubkey), createdAt);
    } on Object catch (error) {
      Log.warning(
        'Failed to persist published preferences timestamp: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
    }
  }

  static Future<Box<dynamic>> openBox() =>
      HiveBoxOpener.open<dynamic>(_boxName);
  static Future<Box<dynamic>> openDirtyBox() =>
      HiveBoxOpener.open<dynamic>(_dirtyBoxName);

  static String _dirtyKey(String pubkey) => '$_dirtyPrefix$pubkey';

  static String _schemaVersionKey(String pubkey) =>
      '$_schemaVersionPrefix$pubkey';

  static String _createdAtKey(String pubkey) => '$_createdAtPrefix$pubkey';
}

/// The DM push-ticket state one account registers: the hashes of its active
/// tickets and of every ticket it revoked, and whether the account is a
/// confirmed protected minor, which registers none.
typedef DmTicketHashes = ({
  String owner,
  Set<String> active,
  Set<String> revoked,
  bool restricted,
});

/// Ticket hashes as published in, or read from, the encrypted kind-3083
/// preferences: `dmTicketHashes` and `dmTicketRevokedHashes`.
typedef DmTicketPublished = ({Set<String> active, Set<String> revoked});

/// Ticket fields to publish. A `null` [revoked] leaves `dmTicketRevokedHashes`
/// out of the payload, which leaves the push service's list as it was.
typedef DmTicketPublish = ({Set<String> active, Set<String>? revoked});

/// The DM push-ticket state read back from the published preferences.
///
/// `active` and `latestRevoked` are the most recently published values of
/// each field. `revoked` is the union over every event read, with
/// `revokedAt` giving each the time of the newest event that listed it, both
/// newest first. `found` is `false` when the relay ran out of events without
/// one carrying ticket fields.
typedef DmTicketRead = ({
  Set<String> active,
  Set<String> latestRevoked,
  Set<String> revoked,
  Map<String, int> revokedAt,
  bool found,
});

/// One account's local ticket state, as the DM repository reports it.
typedef DmTicketFeed = ({
  String owner,
  Set<String> active,
  Set<String> revoked,
});

/// The last ticket publish this device made for an account: when, and a
/// fingerprint of the local ticket state it covered. Never the hashes.
typedef DmTicketDelivery = ({DateTime at, String state});

/// Where the DM push-ticket hashes registered in the encrypted kind-3083
/// preferences come from, and how they are published.
///
/// Only a ticket publish carries the ticket fields. The ordinary consent path
/// publishes preferences without them and never waits on a ticket read: a
/// kind 3083 without the fields leaves the push service's registration as it
/// was.
///
/// A ticket publish fails closed. It reads the account's latest published
/// ticket state first and publishes `(published ∪ local active) − (published
/// ∪ local revoked)` with the union of the revoked hashes, so no device erases
/// another's tickets and a stale device cannot restore a revoked one. When the
/// published state cannot be read, nothing is published, with one exception:
/// a confirmed protected minor publishes a clear without the read, an empty
/// active list with the revoked list left out. It takes back every device's
/// tickets, as the restriction asks, and leaves the push service's
/// revocations as they were.
///
/// Hashes are not secrets the way tickets are, but they identify an account's
/// contacts to the push service, so they never reach a log either.
class DmTicketRegistration {
  /// Creates the registration source.
  const DmTicketRegistration({
    required this.registeredHashes,
    required this.localState,
    required this.absorbRevoked,
    required this.readPublished,
    required this.publish,
    required this.everPublished,
    required this.lastPublished,
    required this.markPublished,
    this.restrictionOf,
    this.enabled = _always,
    this.now = DateTime.now,
    this.debounce = const Duration(seconds: 5),
    this.maxRetries = 3,
  });

  static bool _always() => true;

  /// How often an unchanged ticket state is published again on app start, so
  /// a push service that lost it gets it back. Every publish costs the signer
  /// a read, an encryption and a signature, so it is not every start.
  static const republishInterval = Duration(hours: 24);

  /// Whether tickets may be registered: the kill switch. While it says no,
  /// an account with no local revocations or restriction reads and publishes
  /// nothing. Revocations and a protected minor's clear still check for tickets
  /// another device registered, and register nothing new.
  final bool Function() enabled;

  /// Reads the live restriction before a publish that may have waited.
  final bool Function(String owner)? restrictionOf;

  /// The clock [republishInterval] is measured on.
  final DateTime Function() now;

  /// The last ticket publish this device made for the account, or `null`
  /// when it made none or does not know its details.
  final DmTicketDelivery? Function(String owner) lastPublished;

  /// Emits an account's ticket state whenever it changes. Before the initial
  /// history drain, it may emit an empty state to clear a restricted account.
  final Stream<DmTicketHashes> registeredHashes;

  /// The account's current local ticket state, after revoking the tickets of
  /// peers it blocks or mutes, or `null` while that is not known.
  final Future<DmTicketPublished?> Function(String owner) localState;

  /// Records the hashes other devices revoked, newest first with the time
  /// each was published, so this device never issues, stores or registers
  /// those tickets again.
  final Future<void> Function(String owner, Map<String, int> revokedAt)
  absorbRevoked;

  /// The ticket state the account published, or `null` when it could not be
  /// read or decrypted.
  final Future<DmTicketRead?> Function(String owner) readPublished;

  /// Whether this device has ever published ticket fields for the account.
  /// Once it has, a relay holding none has lost them, and a ticket publish
  /// fails closed rather than start from nothing.
  final bool Function(String owner) everPublished;

  /// Records that this device published ticket fields for the account, and
  /// what that publish covered.
  final Future<void> Function(String owner, DmTicketDelivery delivery)
  markPublished;

  /// Publishes [preferences] with [tickets]; `true` once a relay confirmed
  /// it.
  final Future<bool> Function(
    String owner,
    NotificationPreferences preferences,
    DmTicketPublish tickets,
  )
  publish;

  /// How long a change settles before it is published.
  final Duration debounce;

  /// How many times a failed ticket publish is retried, [debounce] apart.
  final int maxRetries;

  /// [states] of [owner], from the moment [historyDrained] first reports
  /// `true`.
  static Stream<DmTicketFeed> afterHistoryDrain({
    required String owner,
    required Stream<bool> historyDrained,
    required Stream<DmTicketPublished> states,
  }) => historyDrained
      .where((drained) => drained)
      .take(1)
      .asyncExpand(
        (_) => states.map(
          (state) =>
              (owner: owner, active: state.active, revoked: state.revoked),
        ),
      );
}

/// Most hashes one kind-3083 publishes, active and revoked together.
///
/// 2400 hashes of 22 characters, quoted and comma-separated, are about 60 KB
/// of JSON, under NIP-44's 65,535-byte plaintext limit with room for the
/// preferences themselves.
const maxPublishedTicketHashes = 2400;

/// The push service accepts at most this many active hashes per account.
const maxPublishedActiveTicketHashes = 2000;

/// [active] and [revoked], each newest first, cut to [cap] hashes together.
///
/// Active hashes are first limited to the server's active-hash limit (or
/// [cap], if smaller). Revocations fill the remaining space, newest first.
/// `overflow` counts active hashes left out. Every device applies the same
/// rule to the same newest-first lists, so they agree on what is dropped.
@visibleForTesting
({List<String> active, List<String> revoked, int overflow})
capPublishedTicketHashes({
  required Iterable<String> active,
  required Iterable<String> revoked,
  int cap = maxPublishedTicketHashes,
}) {
  final activeList = active.toList();
  final keptActive = activeList
      .take(
        cap < maxPublishedActiveTicketHashes
            ? cap
            : maxPublishedActiveTicketHashes,
      )
      .toList();
  return (
    active: keptActive,
    revoked: revoked.take(cap - keptActive.length).toList(),
    overflow: activeList.length - keptActive.length,
  );
}

/// Why a ticket publish must go out even when nothing changed. Ordered: a
/// later value overrides an earlier one when both are pending.
enum _TicketForce {
  /// Only a change is published.
  none,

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
}

class _PreferenceDeliveryIntent {
  _PreferenceDeliveryIntent(this.preferences, this.owner);

  final NotificationPreferences preferences;
  final AccountPreferenceWriteLease? owner;
  bool delivered = false;
  bool persisted = false;

  bool get isCurrent => owner?.isCurrent ?? true;
}

class NotificationPreferencesService {
  /// Prefix of the per-account flag recording that this device has published
  /// DM push-ticket fields for that account.
  ///
  /// Pubkey-scoped, so it cannot carry over to another account. It is removed
  /// when the account is removed from the device, and by the sweep of
  /// accounts the device no longer knows.
  static const ticketsPublishedPrefix = 'dm_push_tickets_published.';

  /// The [ticketsPublishedPrefix] flag of [pubkey]. Its presence says this
  /// device published ticket fields; its value is [encodeTicketDelivery].
  static String ticketsPublishedStorageKey(String pubkey) =>
      '$ticketsPublishedPrefix${pubkey.toLowerCase()}';

  /// [delivery] as stored under [ticketsPublishedStorageKey].
  static String encodeTicketDelivery(DmTicketDelivery delivery) =>
      '${delivery.at.millisecondsSinceEpoch}:${delivery.state}';

  /// The delivery [stored] under [ticketsPublishedStorageKey] holds, or
  /// `null` when it holds none: nothing, or the bare flag an earlier build
  /// wrote.
  static DmTicketDelivery? decodeTicketDelivery(Object? stored) {
    if (stored is! String) return null;
    final separator = stored.indexOf(':');
    if (separator <= 0) return null;
    final at = int.tryParse(stored.substring(0, separator));
    if (at == null) return null;
    return (
      at: DateTime.fromMillisecondsSinceEpoch(at),
      state: stored.substring(separator + 1),
    );
  }

  NotificationPreferencesService({
    required NotificationPreferencesStore store,
    required String? Function() currentPubkey,
    required Future<bool> Function(String pubkey, NotificationPreferences prefs)
    publishPreferences,
    AccountPreferenceStore? accountPreferences,
    void Function(String pubkey)? onStillDirty,
    DmTicketRegistration? dmTickets,
  }) : _dmTickets = dmTickets,
       _accountPreferences = accountPreferences,
       _store = store,
       _currentPubkey = currentPubkey,
       _publishPreferences = publishPreferences,
       _onStillDirty = onStillDirty {
    _accountSubscription = _accountPreferences?.changes.listen((_) {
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
  StreamSubscription<DmTicketHashes>? _ticketSubscription;

  /// The latest ticket state of each account, once its history drained.
  final _localTicketStates = <String, DmTicketHashes>{};

  /// The local state last covered by a delivered ticket publish, per account.
  final _deliveredTicketStates = <String, DmTicketHashes>{};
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
      _sameSet(a.revoked, b.revoked);

  /// Stored in place of a fingerprint after a publish that carried only
  /// revocations, the switch being off. No fingerprint equals it.
  static const _revocationsOnlyState = 'revocations-only';

  /// A fingerprint of [state], for telling whether the state a publish
  /// covered is still the local one without storing its hashes.
  static String _ticketStateFingerprint(DmTicketHashes state) {
    final active = state.active.toList()..sort();
    final revoked = state.revoked.toList()..sort();
    return sha256
        .convert(
          utf8.encode(
            jsonEncode([state.restricted, active, revoked]),
          ),
        )
        .toString();
  }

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
      // Published within the day, nothing changed since, and no tombstone
      // to check on: an app start costs the signer nothing. A device that
      // holds tombstones always reads: another device may have published
      // from a stale read and dropped one, and a revoked ticket must not
      // stay registered for the rest of the day.
      if (recent &&
          !update.restricted &&
          update.revoked.isEmpty &&
          last!.state == _ticketStateFingerprint(update)) {
        _deliveredTicketStates[update.owner] = update;
        return;
      }
      // Otherwise the full lists go out again at most once a day, so a push
      // service that lost them, or never saw this account, gets them back.
      _scheduleTicketPublish(
        update.owner,
        attempt: 0,
        force: recent ? _TicketForce.none : _TicketForce.appStart,
      );
      return;
    }
    final delivered = _deliveredTicketStates[update.owner];
    if (delivered != null && _sameTicketState(delivered, update)) return;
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

  /// Publishes the ticket state of [pubkey] with its current preferences:
  /// the union of the published and local active hashes, minus the union of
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
  /// published state is unreadable or lost, unless this run already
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
    final everPublished = dmTickets.everPublished(pubkey);
    final tracked = _localTicketStates[pubkey];
    if (tracked == null) return _TicketOutcome.unchanged;
    final preferences = await loadPreferences();
    if (!isCurrent()) {
      return _ticketFailed(pubkey, 'the signed-in account changed');
    }
    final alertsOn = preferences.directMessagesEnabled && registering;
    final forced =
        registering &&
        switch (force) {
          _TicketForce.none => false,
          _TicketForce.appStart => alertsOn,
          _TicketForce.afterConsent => alertsOn || everPublished,
        };
    final delivered = _deliveredTicketStates[pubkey];
    final newRevocations =
        !(delivered?.revoked.containsAll(tracked.revoked) ??
            tracked.revoked.isEmpty);
    if (!alertsOn && !tracked.restricted && !newRevocations && !forced) {
      return registering ? _TicketOutcome.unchanged : _TicketOutcome.disabled;
    }
    final read = await dmTickets.readPublished(pubkey);
    if (!isCurrent()) {
      return _ticketFailed(pubkey, 'the signed-in account changed');
    }
    final restricted = _isTicketRestricted(pubkey);
    // A restriction-only signal can precede the history feed. If the verdict
    // cleared in the meantime, wait for real ticket state before registering.
    if (tracked.restricted && !restricted) return _TicketOutcome.unchanged;
    final readable = read != null && (read.found || !everPublished);
    if (!readable) {
      // An explicit restriction clear needs no read-back or local publish
      // history: another device may have registered tickets. It registers
      // nothing and leaves revocation hashes untouched.
      if (!restricted || delivered?.restricted == true) {
        return _ticketFailed(
          pubkey,
          read == null
              ? 'its published ticket state could not be read'
              : 'the relay holds none of the ticket fields this device '
                    'published',
        );
      }
      return _publishTicketClear(pubkey, isCurrent);
    }
    final published = read;
    // The switch belongs to a device, while registration belongs to the
    // account. A device that never published can still revoke another
    // device's tickets, but has nothing to change if none are registered.
    if (!registering && !everPublished && !published.found) {
      return _TicketOutcome.disabled;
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
      if (published.active.isEmpty) return _TicketOutcome.unchanged;
      return _publishTicketClear(pubkey, isCurrent);
    }
    // Newest first. The published revocations were just absorbed into the
    // local list at the times they were published, so the local order is
    // the order of all of them.
    final allRevoked = {...local.revoked, ...published.revoked};
    final capped = capPublishedTicketHashes(
      // Without consent or with registration off, keep the active hashes
      // already registered and hold back new local tickets.
      active: restricted
          ? const <String>[]
          : ({if (alertsOn) ...local.active, ...published.active}
              ..removeAll(allRevoked)),
      revoked: allRevoked,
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
      active: local.active,
      revoked: local.revoked,
      restricted: restricted,
    );
    // When the local tickets were held back, the record must not match their
    // fingerprint: the next start has them to register.
    final coveredState = alertsOn || (registering && restricted)
        ? _ticketStateFingerprint(covered)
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
      _deliveredTicketStates[pubkey] = covered;
      // Remember what the last publish now covers, so the next app start
      // need not read it back. Its time stands: nothing was published.
      final last = dmTickets.lastPublished(pubkey);
      if (last != null) {
        await dmTickets.markPublished(pubkey, (
          at: last.at,
          state: coveredState,
        ));
      }
      return registering ? _TicketOutcome.unchanged : _TicketOutcome.disabled;
    }
    final sent = await _serializePublication(pubkey, () async {
      if (!isCurrent()) return false;
      final latest = await loadPreferences();
      if (!isCurrent() ||
          (latest.directMessagesEnabled && dmTickets.enabled()) != alertsOn ||
          _isTicketRestricted(pubkey) != restricted) {
        return false;
      }
      return dmTickets.publish(pubkey, latest, (
        active: active,
        revoked: revoked,
      ));
    });
    if (!sent) {
      return _ticketFailed(pubkey, 'it was not published and confirmed');
    }
    await dmTickets.markPublished(pubkey, (
      at: dmTickets.now(),
      state: coveredState,
    ));
    _deliveredTicketStates[pubkey] = covered;
    // What went out is what the relay already held, read a moment ago: no
    // other device's change could have been dropped, so nothing is read back.
    return matchesPublished
        ? _TicketOutcome.republished
        : _TicketOutcome.published;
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
    final sent = await _serializePublication(pubkey, () async {
      if (!isCurrent() || !_isTicketRestricted(pubkey)) {
        return false;
      }
      final latest = await loadPreferences();
      if (!isCurrent() || !_isTicketRestricted(pubkey)) return false;
      return dmTickets.publish(pubkey, latest, (
        active: <String>{},
        revoked: null,
      ));
    });
    if (!sent) {
      return _ticketFailed(
        pubkey,
        'its protected-minor clear was not published and confirmed',
      );
    }
    await dmTickets.markPublished(pubkey, (
      at: dmTickets.now(),
      state: _ticketStateFingerprint(covered),
    ));
    _deliveredTicketStates[pubkey] = covered;
    return _TicketOutcome.published;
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

  Future<void> _markDirty(
    String pubkey,
    NotificationPreferences preferences,
  ) async {
    final previous = _deliveryIntents[pubkey];
    if (previous == null ||
        !previous.isCurrent ||
        previous.preferences != preferences) {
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
    final preferences = await loadPreferences();
    if (_disposed || request != _refreshRequest || pubkey != _currentPubkey()) {
      return;
    }
    if (preferences == _lastAccountPreferences &&
        pubkey == _lastAccountPubkey) {
      return;
    }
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
    if (!_disposed &&
        outcome == NotificationPreferencesSyncOutcome.stillDirty) {
      _onStillDirty?.call(pubkey);
    }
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
  }

  final NotificationPreferencesStore _store;
  final String? Function() _currentPubkey;
  final Future<bool> Function(String pubkey, NotificationPreferences prefs)
  _publishPreferences;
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
          final defaults = const NotificationPreferences().toJson();
          // Seeding captures the fixed repository synchronously and cancels its
          // projection on a switch. Reads do not need mutation-lease errors.
          await account.seedLegacyNotificationPreferences({
            if (legacy != null)
              for (final entry in legacy.toJson().entries)
                if (entry.key !=
                        NotificationPreference.directMessagesEnabled.name &&
                    entry.value != defaults[entry.key])
                  'notifications/${entry.key}': entry.value,
          });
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
      _updatePreferences(
        prefs.toJson(),
        replaceAll: true,
      ).whenComplete(_notifyPreferenceChanged);

  /// Records one choice without replacing other, possibly newer, fields.
  Future<void> updatePreference(
    NotificationPreference preference,
    bool enabled,
  ) => _updatePreferences({
    preference.name: enabled,
  }, replaceAll: false).whenComplete(_notifyPreferenceChanged);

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
        final effective = await loadPreferences();
        write.ensureCurrent();
        if (_disposed || owner != _currentPubkey()) return;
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
                    if (!_disposed &&
                        outcome ==
                            NotificationPreferencesSyncOutcome.stillDirty) {
                      _onStillDirty?.call(owner);
                    }
                  })
                  .catchError((Object error, StackTrace stack) {
                    if (!_disposed) _onStillDirty?.call(owner);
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

  Future<void> resetToDefaults() async {
    final write = _accountPreferences?.captureWrite();
    if (_accountPreferences?.isBound ?? false) {
      await write!.writeValues({
        for (final field in AccountPreferenceRegistry.notificationFields)
          'notifications/$field': null,
      });
    }
    write?.ensureCurrent();
    await updatePreferences(const NotificationPreferences());
    write?.ensureCurrent();
  }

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

  /// Marks preferences dirty when the last published kind list predates
  /// [publishedKindsSchemaVersion].
  ///
  /// Without this, an upgrading user's stored preferences read back with
  /// new flags enabled locally while the push service still holds the old
  /// kind list — the settings screen shows a notification type switched on
  /// that the service is filtering out, and nothing ever republishes because
  /// only an explicit user edit marks dirty.
  ///
  /// Marking dirty rather than publishing directly reuses the caller's
  /// readiness gating and retry handling.
  Future<bool> markDirtyIfSchemaOutdated(String pubkey) async {
    final write = _accountPreferences?.captureWrite();
    final published = await _store.loadPublishedSchemaVersion(pubkey);
    if (published == publishedKindsSchemaVersion) return false;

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
      if (!read.succeeded && intent?.delivered == true) {
        // Delivery already succeeded. Do not overwrite an unread newer outbox
        // value just to retry cleanup; wait for a readable snapshot.
        return NotificationPreferencesSyncOutcome.stillDirty;
      }
      final latest = intent?.preferences ?? dirty;
      if (latest == null) {
        return read.succeeded
            ? NotificationPreferencesSyncOutcome.nothingToDrain
            : NotificationPreferencesSyncOutcome.stillDirty;
      }
      if (intent?.delivered == true && read.succeeded && dirty == null) {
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
      return _publishSnapshot(pubkey, latest, isCurrent, intent);
    });
  }

  Future<NotificationPreferencesSyncOutcome> _publishSnapshot(
    String pubkey,
    NotificationPreferences preferences,
    bool Function() isCurrent,
    _PreferenceDeliveryIntent? intent,
  ) async {
    if (!(intent?.delivered ?? false)) {
      final published = await _publishPreferences(pubkey, preferences);
      if (!published || !isCurrent()) {
        return NotificationPreferencesSyncOutcome.stillDirty;
      }
      // Consent publishes carry no ticket fields, so follow each with a ticket
      // publish, even an unchanged one: a reader pages back to the newest
      // ticket-bearing event, and this keeps it close. It also registers the
      // tickets again after alerts come back on.
      _scheduleTicketPublish(
        pubkey,
        attempt: 0,
        force: _TicketForce.afterConsent,
      );
      // A cleanup/read failure must not repeat an already accepted delivery,
      // including an equal explicit choice queued while this delivery ran.
      if (intent != null) intent.delivered = true;
      final current = _deliveryIntents[pubkey];
      if (current != null &&
          current.isCurrent &&
          current.preferences == preferences) {
        current.delivered = true;
      }
    }

    // Recorded only after the publish lands, so a failed publish leaves the
    // marker behind and the next readiness pass retries.
    await _store.savePublishedSchemaVersion(
      pubkey,
      publishedKindsSchemaVersion,
    );
    await _store.clearDirtyIfMatches(pubkey, preferences);
    final read = await _store.readDirty(pubkey);
    if (!read.succeeded || read.preferences != null) {
      return NotificationPreferencesSyncOutcome.stillDirty;
    }
    final current = _deliveryIntents[pubkey];
    if (current?.delivered == true) {
      _deliveryIntents.remove(pubkey);
    }
    return NotificationPreferencesSyncOutcome.publishedAndCleared;
  }
}
