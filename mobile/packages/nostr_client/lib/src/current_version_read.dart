// ABOUTME: What NostrClient.readCurrentVersion learned about one replaceable
// ABOUTME: or addressable address: its newest version, none, or not knowable.

import 'package:nostr_sdk/nostr_sdk.dart' show Event;

/// The current version of one replaceable or addressable event, read with
/// every relay settled by `NostrClient.readCurrentVersion`.
///
/// Build a replacement only on [CurrentVersionFound] or
/// [CurrentVersionAbsent]. On [CurrentVersionFailed] a relay may hold a newer
/// version nobody heard, and publishing over it deletes whatever only that
/// relay holds. Switch over all three: an `is CurrentVersionFound` test alone
/// treats a failed read as an absent one.
sealed class CurrentVersionRead {
  /// Base constructor for the three outcomes.
  const CurrentVersionRead();
}

/// Every relay answered, and [event] is the newest version any of them holds:
/// the latest `created_at`, then the lowest id (NIP-01).
final class CurrentVersionFound extends CurrentVersionRead {
  /// The read found [event].
  const CurrentVersionFound(this.event);

  /// The current version, signed by the author that was asked for.
  final Event event;
}

/// Every relay answered, and none holds a version.
final class CurrentVersionAbsent extends CurrentVersionRead {
  /// The read found nothing.
  const CurrentVersionAbsent();
}

/// At least one relay did not provide a complete answer, so the current
/// version is unknown, even when another relay returned one.
final class CurrentVersionFailed extends CurrentVersionRead {
  /// The read could not finish; [noRelay] says whether anything was asked.
  const CurrentVersionFailed({
    required this.noRelay,
    this.answeredRelays = const [],
    this.unansweredRelays = const [],
    this.incompleteRelays = const [],
  });

  /// Whether no relay took the read at all, as when the device is offline, the
  /// user's relay list could not be looked up, or the client is still starting.
  final bool noRelay;

  /// The relays that did answer.
  ///
  /// Empty when every relay stayed silent or out of reach, which points at
  /// the connection rather than at one relay.
  final List<String> answeredRelays;

  /// The relays whose answer is missing, as the user's list or the caller
  /// spells them.
  ///
  /// Empty when there were no relay addresses to ask, or every relay sent
  /// EOSE. See [incompleteRelays] for EOSEs that declared withheld events.
  final List<String> unansweredRelays;

  /// Relays that answered but reported withholding matching events (NIP-67).
  /// These relays can also appear in [answeredRelays].
  final List<String> incompleteRelays;
}
