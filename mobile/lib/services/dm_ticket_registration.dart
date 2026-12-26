// ABOUTME: The port through which notification preferences register an
// ABOUTME: account's DM push-ticket hashes.

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dm_repository/dm_repository.dart'
    show DmTicketRegistrationSnapshot, DmTicketState;
import 'package:openvine/models/notification_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The DM push-ticket state one account registers: the hashes of its active
/// tickets, its revocations and its temporarily withheld hashes. A
/// confirmed protected minor registers no active hashes.
typedef DmTicketHashes = ({
  String owner,
  Set<String> active,
  Set<String> revoked,
  Set<String> withheld,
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
/// one carrying ticket fields. `activeFound` and `revokedFound` distinguish
/// explicit empty lists from lists missing from relay history.
typedef DmTicketRead = ({
  Set<String> active,
  Set<String> latestRevoked,
  Set<String> revoked,
  Map<String, int> revokedAt,
  bool found,
  bool activeFound,
  bool revokedFound,
});

/// One account's local ticket state, as the DM repository reports it.
typedef DmTicketFeed = ({
  String owner,
  Set<String> active,
  Set<String> revoked,
  Set<String> withheld,
});

/// The last ticket publish this device made for an account: when, and a
/// fingerprint of the local ticket state it covered. Never the hashes.
typedef DmTicketDelivery = ({DateTime at, String state});

/// The exact destination of a ticket registration. Different relays can use
/// the same push key, and a ticket authorizes one HTTP notify endpoint.
typedef DmTicketRegistrationScope = ({
  String relayUrl,
  String notifyUrl,
  String pushServicePubkey,
});

/// Ticket deliveries for one destination, kept under the existing account
/// preference key so removing an account clears all of its destinations.
class DmTicketDeliveryStore {
  DmTicketDeliveryStore(this._prefs, DmTicketRegistrationScope scope)
    : _prefix =
          '${jsonEncode([scope.relayUrl, scope.notifyUrl, scope.pushServicePubkey])} ';

  /// Prefix of the per-account flag recording that this device has published
  /// DM push-ticket fields for that account.
  ///
  /// Pubkey-scoped, so it cannot carry over to another account. It is removed
  /// when the account is removed from the device, and by the sweep of
  /// accounts the device no longer knows.
  static const ticketsPublishedPrefix = 'dm_push_tickets_published.';

  /// The key for all destinations [pubkey] published ticket fields to.
  static String ticketsPublishedStorageKey(String pubkey) =>
      '$ticketsPublishedPrefix${pubkey.toLowerCase()}';

  /// [delivery] as stored for one registration destination.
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

  final SharedPreferences _prefs;
  final String _prefix;
  static const _unbound = 'unbound';

  List<String> _records(String owner) {
    final stored = _prefs.get(
      ticketsPublishedStorageKey(owner),
    );
    if (stored == null) return const [];
    if (stored is List && stored.every((entry) => entry is String)) {
      return stored.cast<String>();
    }
    // Both the old boolean and the old timestamp/fingerprint lack a destination.
    return const [_unbound];
  }

  /// A legacy publish may have gone to any service.
  bool hasUnboundPublication(String owner) =>
      _records(owner).contains(_unbound);

  /// Whether this device published for this owner at this exact destination.
  bool everPublished(String owner) =>
      _records(owner).any((entry) => entry.startsWith(_prefix));

  /// The last confirmed delivery at this destination.
  DmTicketDelivery? lastPublished(String owner) {
    for (final entry in _records(owner)) {
      if (entry.startsWith(_prefix)) {
        return decodeTicketDelivery(
          entry.substring(_prefix.length),
        );
      }
    }
    return null;
  }

  /// Merge at completion so an older in-flight publish preserves other services.
  Future<void> markPublished(
    String owner,
    DmTicketDelivery delivery,
  ) => _prefs.setStringList(
    ticketsPublishedStorageKey(owner),
    [
      for (final entry in _records(owner))
        if (!entry.startsWith(_prefix)) entry,
      '$_prefix${encodeTicketDelivery(delivery)}',
    ],
  );
}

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
/// ∪ local revoked ∪ local withheld)` with the union of the known revocations. When the
/// published state cannot be read or relay history lacks the active list,
/// a confirmed protected minor still publishes a clear. An empty active
/// list takes back every device's tickets. Omitting the revoked list leaves
/// the push service's revocations as they were.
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
    this.hasUnboundPublication = _noUnboundPublication,
    this.restrictionOf,
    this.enabled = _always,
    this.now = DateTime.now,
    this.debounce = const Duration(seconds: 5),
    this.maxRetries = 3,
  });

  static bool _always() => true;
  static bool _noUnboundPublication(String _) => false;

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
  final Future<DmTicketRegistrationSnapshot?> Function(String owner) localState;

  /// Records the hashes other devices revoked, newest first with the time
  /// each was published, so this device never issues, stores or registers
  /// those tickets again.
  final Future<void> Function(String owner, Map<String, int> revokedAt)
  absorbRevoked;

  /// The ticket state the account published, or `null` when it could not be
  /// read or decrypted.
  final Future<DmTicketRead?> Function(String owner) readPublished;

  /// Whether an older device record proves publication for the account but
  /// leaves the destination unknown. An empty relay is ambiguous in that case.
  final bool Function(String owner) hasUnboundPublication;

  /// Whether this device has published for this account at this destination.
  /// Once it has, a relay holding none has lost them, and a ticket publish
  /// fails closed rather than start from nothing.
  final bool Function(String owner) everPublished;

  /// Records that this device published ticket fields for the account, and
  /// what that publish covered.
  final Future<void> Function(String owner, DmTicketDelivery delivery)
  markPublished;

  /// Publishes the ticket fields once the relay confirms. The publisher
  /// must check [isTicketWorkCurrent] before encryption, signing and submission.
  final Future<bool> Function(
    String owner,
    NotificationPreferences preferences,
    DmTicketPublish tickets,
    bool Function() isTicketWorkCurrent,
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
    required Stream<DmTicketState> states,
  }) => historyDrained
      .where((drained) => drained)
      .take(1)
      .asyncExpand(
        (_) => states.map(
          (state) => (
            owner: owner,
            active: state.active,
            revoked: state.revoked,
            withheld: state.withheld,
          ),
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

/// Identifies the confirmed active and revoked fields and restriction state.
/// Set iteration order and locally withheld candidates do not affect coverage.
String ticketDeliveryFingerprint(DmTicketHashes state) {
  final active = state.active.toList()..sort();
  final revoked = state.revoked.toList()..sort();
  final bytes = utf8.encode(jsonEncode([state.restricted, active, revoked]));
  return 'wire2:${sha256.convert(bytes)}';
}

/// Merges local evidence with remote fields as retained by the server.
({List<String> active, List<String> revoked, int overflow})
projectTicketRegistration({
  required DmTicketRegistrationSnapshot local,
  required DmTicketRead published,
  required bool registerLocal,
  required bool restricted,
}) {
  // At saturation all contact alerts have stopped. Keep the confirmed subset
  // stable across devices, even if they learn different further revocations.
  final revoked = {
    if (published.latestRevoked.length >= maxPublishedTicketHashes)
      ...published.latestRevoked,
    ...local.revoked,
    ...published.revoked,
  };
  final active = <String>{};
  if (!restricted) {
    if (registerLocal) active.addAll(local.active);
    active
      ..addAll(published.active)
      ..removeAll(revoked)
      ..removeAll(local.withheld);
  }
  return capPublishedTicketHashes(active: active, revoked: revoked);
}

/// [active] and [revoked], each newest first, cut to [cap] hashes together.
///
/// Revocations take priority. At 2,400 distinct revocations the server stops
/// contact alerts. Below that threshold active hashes use the remaining space,
/// up to the active-hash limit. The overflow counts omitted active hashes.
({List<String> active, List<String> revoked, int overflow})
capPublishedTicketHashes({
  required Iterable<String> active,
  required Iterable<String> revoked,
  int cap = maxPublishedTicketHashes,
}) {
  final keptRevoked = revoked.toSet().take(cap).toList();
  final remaining = cap - keptRevoked.length;
  final activeList = active.toSet();
  final keptActive = activeList
      .take(
        remaining < maxPublishedActiveTicketHashes
            ? remaining
            : maxPublishedActiveTicketHashes,
      )
      .toList();
  return (
    active: keptActive,
    revoked: keptRevoked,
    overflow: activeList.length - keptActive.length,
  );
}
