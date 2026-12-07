// ABOUTME: The port through which notification preferences register an
// ABOUTME: account's DM push-ticket hashes.

import 'package:openvine/models/notification_preferences.dart';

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
/// ∪ local revoked)` with the union of the known revocations. When the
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
