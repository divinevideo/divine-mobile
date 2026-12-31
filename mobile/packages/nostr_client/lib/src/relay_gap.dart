// ABOUTME: Sorts the relays that kept a strict read from finishing by what the
// ABOUTME: user can do: check the connection, try again, or remove a relay.

import 'package:equatable/equatable.dart';
import 'package:nostr_client/src/current_version_read.dart';
import 'package:nostr_client/src/relay_manager.dart';

/// Why a replacement was not built: which relays left the current version
/// unknown, sorted by what the user can do about it.
sealed class RelayGap extends Equatable {
  const RelayGap._();

  /// What kept [read] from finishing, where [defaultRelayUrl] is Divine's own
  /// relay.
  ///
  /// Null when every relay answered in full and the read ran out of time after
  /// that, so there is no relay to name.
  static RelayGap? of(
    CurrentVersionFailed read, {
    required String defaultRelayUrl,
  }) {
    if (read.answeredRelays.isEmpty) return const NoRelayAnswered();
    final urls = {...read.unansweredRelays, ...read.incompleteRelays};
    if (urls.isEmpty) return null;
    final defaultRelay = normalizeRelayUrl(defaultRelayUrl);
    if (urls.any((url) => normalizeRelayUrl(url) == defaultRelay)) {
      return const DefaultRelayUnanswered();
    }
    return RelaysUnanswered(urls.map(_withoutSecrets).toSet().toList());
  }

  /// [relayUrl] without its login, query and fragment, which can hold a secret.
  static String _withoutSecrets(String relayUrl) {
    final uri = Uri.parse(relayUrl);
    return Uri(
      scheme: uri.scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: uri.path,
    ).toString();
  }
}

/// No relay answered, which points at the connection rather than at a relay.
final class NoRelayAnswered extends RelayGap {
  /// Creates the gap.
  const NoRelayAnswered() : super._();

  @override
  List<Object?> get props => const [];
}

/// Divine's own relay did not answer in full.
///
/// Nobody is asked to remove that one, so only trying again helps, whichever
/// other relays stayed silent too.
final class DefaultRelayUnanswered extends RelayGap {
  /// Creates the gap.
  const DefaultRelayUnanswered() : super._();

  @override
  List<Object?> get props => const [];
}

/// Relays the user can remove did not answer in full.
final class RelaysUnanswered extends RelayGap {
  /// Creates the gap left by [urls].
  const RelaysUnanswered(this.urls) : super._();

  /// Their addresses, without a login, query or fragment. At least one.
  final List<String> urls;

  @override
  List<Object?> get props => [urls];
}
