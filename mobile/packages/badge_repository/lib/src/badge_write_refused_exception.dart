import 'package:nostr_client/nostr_client.dart' show RelayGap;

/// A badge write that was refused rather than published, because the version
/// it would replace could not be trusted to be current.
///
/// Thrown when the relays cannot confirm the latest version, when the
/// signed-in account changes during the write, or when the replacement would
/// have to be stamped past the clock window. These are expected network and
/// session conditions, not programming errors.
class BadgeWriteRefusedException implements Exception {
  const BadgeWriteRefusedException(this.message, {this.gap});

  final String message;

  /// Which relays kept the profile badge list from being read, or null when
  /// they were not the reason or none can be named.
  final RelayGap? gap;

  @override
  String toString() => 'BadgeWriteRefusedException: $message';
}

/// Why a badge definition (`kind:30009`) was refused.
///
/// A definition is replaced whole, for everyone who holds the badge too, so
/// one goes out only when every relay has said what it holds.
sealed class BadgeDefinitionRefusedException
    extends BadgeWriteRefusedException {
  const BadgeDefinitionRefusedException._(super.message);
}

/// No relay answered, which points at the connection rather than at a relay.
final class BadgeRelaysUnreachableException
    extends BadgeDefinitionRefusedException {
  const BadgeRelaysUnreachableException() : super._('No relay answered');
}

/// The primary relay did not provide a complete answer.
///
/// It is asked even when it is not in the user's list, so removing it from
/// there does not get the write through: only trying again does.
final class BadgePrimaryRelayUnansweredException
    extends BadgeDefinitionRefusedException {
  const BadgePrimaryRelayUnansweredException()
    : super._('No complete answer from the primary relay');
}

/// Some of the user's relays did not provide a complete answer.
final class BadgeRelaysUnansweredException
    extends BadgeDefinitionRefusedException {
  // Only how many: this text is logged, and an address can carry a login.
  BadgeRelaysUnansweredException(this.relays)
    : super._("No complete answer from ${relays.length} of the user's relays");

  /// The relays without a complete answer, as the user's list spells them.
  final List<String> relays;
}

/// Every relay answered, and none holds the badge being edited any more.
final class BadgeDefinitionMissingException
    extends BadgeDefinitionRefusedException {
  const BadgeDefinitionMissingException()
    : super._('No relay holds the badge any more');
}

/// The user already has a badge under [identifier].
final class BadgeIdentifierTakenException
    extends BadgeDefinitionRefusedException {
  const BadgeIdentifierTakenException(this.identifier)
    : super._('The identifier is already in use');

  final String identifier;
}
