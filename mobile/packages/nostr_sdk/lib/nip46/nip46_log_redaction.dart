// ABOUTME: Redacts NIP-46 pairing URLs (nostrconnect:// and bunker://) for logs
// ABOUTME: so secrets, nsec values, and full pairing URIs are never emitted.

import '../client_utils/keys.dart';
import '../nip19/nip19.dart';
import '../nip19/pubkey_for_logs.dart';

/// Marker emitted when a value handed to [redactNip46UrlForLogs] is not a valid
/// NIP-46 URI. Never echoes the raw input.
const redactedNip46UrlPlaceholder = '[redacted-nip46-url]';

/// Renders a NIP-46 `nostrconnect://` or `bunker://` URI as a safe diagnostic
/// summary suitable for logs.
///
/// Never emits `secret=`, pairing secret values, `nsec` / `ncryptsec` values,
/// query parameter values, userinfo, fragments, or a full `nostrconnect://` /
/// `bunker://` URI. Preserves non-sensitive diagnostics: scheme, validated
/// pubkey via [pubkeyForLogs] (full npub + hex), relay count, and (for
/// `nostrconnect`) callback/permissions presence.
///
/// Never throws — malformed or non-NIP-46 inputs return
/// [redactedNip46UrlPlaceholder] without echoing the input.
String redactNip46UrlForLogs(String? url) {
  if (url == null) return '<null>';
  final trimmed = url.trim();
  if (trimmed.isEmpty) return '<empty>';

  final uri = Uri.tryParse(trimmed);
  if (uri == null) return redactedNip46UrlPlaceholder;

  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'nostrconnect' && scheme != 'bunker') {
    return redactedNip46UrlPlaceholder;
  }

  final Map<String, List<String>> params;
  try {
    params = uri.queryParametersAll;
  } on FormatException {
    return redactedNip46UrlPlaceholder;
  }

  final relayCount = (params['relay'] ?? const <String>[])
      .where((relay) => relay.trim().isNotEmpty)
      .length;
  final pubkey = _safePubkeyForLogs(uri.host);

  if (scheme == 'nostrconnect') {
    final hasCallback = (params['callback'] ?? const <String>[]).any(
      (value) => value.trim().isNotEmpty,
    );
    final hasPerms = (params['perms'] ?? const <String>[]).any(
      (value) => value.trim().isNotEmpty,
    );
    return 'scheme=nostrconnect, clientPubkey=$pubkey, relays=$relayCount, '
        'hasCallback=$hasCallback, hasPerms=$hasPerms';
  }

  return 'scheme=bunker, remoteSignerPubkey=$pubkey, relays=$relayCount';
}

String _safePubkeyForLogs(String host) {
  if (host.isEmpty) return '<empty>';
  if (keyIsValid(host)) {
    return pubkeyForLogs(host);
  }
  if (host.startsWith('npub1')) {
    final decodedHex = Nip19.decode(host);
    if (keyIsValid(decodedHex) && Nip19.encodePubKey(decodedHex) == host) {
      return pubkeyForLogs(decodedHex);
    }
  }
  return '<redacted>';
}
