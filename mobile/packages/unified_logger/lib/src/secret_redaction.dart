// ABOUTME: Patterns for Nostr private keys and the redaction the log sink
// ABOUTME: applies, so no log line can carry an nsec or ncryptsec (#10385),
// ABOUTME: or the values a failed database statement bound (#12017).

/// Nostr private keys: bech32 `nsec` and NIP-49 `ncryptsec`, in any case.
///
/// Any length matches: an nsec cut short is still most of the key, and the
/// same logs carry the account's pubkey to check guesses against.
///
/// Neither can match a public id: bech32 data has no `1` and hex has no `n`
/// or `s`, so `nsec1` and `ncryptsec1` never occur inside one.
final List<RegExp> nostrPrivateKeyPatterns = List.unmodifiable([
  RegExp('nsec1[a-z0-9]+', caseSensitive: false),
  RegExp('ncryptsec1[a-z0-9]+', caseSensitive: false),
]);

/// Replacement for a redacted key.
const redactedNostrPrivateKey = '[REDACTED]';

// One scan that rules out almost every log line before the full patterns run.
final _mayCarryNostrPrivateKey = RegExp(
  'n(?:crypt)?sec1',
  caseSensitive: false,
);

/// [text] with every Nostr private key replaced by
/// [redactedNostrPrivateKey].
///
/// The log sink applies this to every line, so a key that reaches a `Log`
/// call through an untrusted value, such as a link, is never stored.
String redactNostrPrivateKeys(String text) {
  if (!_mayCarryNostrPrivateKey.hasMatch(text)) return text;
  var redacted = text;
  for (final pattern in nostrPrivateKeyPatterns) {
    redacted = redacted.replaceAll(pattern, redactedNostrPrivateKey);
  }
  return redacted;
}

/// A private DM push ticket beside the name that labels it:
///
/// * the `dm_push_ticket` tag that carries it in a rumor, as rumor JSON, the
///   same JSON escaped inside a database error's statement parameters, or a
///   Dart list's `toString`;
/// * a JSON `"ticket"` key, as in a DM alert request body and the `notify`
///   object of a remote signing request, with optional whitespace, plain or
///   escaped;
/// * the `ticket` field of a generated database row or companion's
///   `toString`, `ticket: <hex>` or `ticket: Value(<hex>)`.
///
/// Group 1 keeps the label and separator, so only the value goes.
///
/// A ticket is 64 hex characters, like every public event id and pubkey, so
/// it can only be recognised by its label. An unlabelled one, such as a
/// statement parameter a database error quotes on its own, is not.
final List<RegExp> dmPushTicketPatterns = List.unmodifiable([
  RegExp(r'(dm_push_ticket\W{1,16})[0-9a-fA-F]{64}'),
  RegExp(r'("ticket\\*"\s*:\s*\\*")[0-9a-fA-F]{64}'),
  RegExp(r'(\bticket: (?:Value\()?)[0-9a-fA-F]{64}'),
]);

/// [text] with the value of every DM push ticket replaced by
/// [redactedNostrPrivateKey].
String redactDmPushTickets(String text) {
  if (!text.contains('dm_push_ticket') &&
      !text.contains('"ticket') &&
      !text.contains('ticket: ')) {
    return text;
  }
  var redacted = text;
  for (final pattern in dmPushTicketPatterns) {
    redacted = redacted.replaceAllMapped(
      pattern,
      (match) => '${match[1]}$redactedNostrPrivateKey',
    );
  }
  return redacted;
}

/// Where package:sqlite3 starts quoting a failed statement, after the header
/// that carries the result code.
const _sqliteCausingStatement = '\n  Causing statement';

/// What package:sqlite3 writes between that statement and its bound values.
const _sqliteBoundValues = ', parameters: ';

/// [text] cut at the values its first SQLite causing statement bound
/// (#12017).
///
/// The values are message text, rumor JSON and pubkeys, and one of them can
/// span lines, so no later point in the text is safe to resume from. The
/// SQL statement itself stays. Bind private values as parameters so they can
/// be removed from reports.
String _redactSqliteBoundValues(String text) {
  final statement = text.indexOf(_sqliteCausingStatement);
  if (statement < 0) return text;
  final values = text.indexOf(_sqliteBoundValues, statement);
  if (values < 0) return text;
  return '${text.substring(0, values)}$_sqliteBoundValues'
      '$redactedNostrPrivateKey';
}

/// NIP-46 pairing URIs (`nostrconnect://` and `bunker://`) carrying an
/// authority or query string (#3356).
///
/// The `secret=` query parameter authenticates the NIP-46 pairing handshake
/// and must never reach logs. Bare scheme mentions in prose (such as
/// `Initiating nostrconnect:// session...` or backticked `` `bunker://` ``)
/// do not match. A double-quoted URI is redacted through its closing quote
/// (respecting escapes), keeping surrounding JSON fields. For an unquoted
/// URI, redact through the end of the line: malformed pasted values may
/// include spaces or punctuation, so a token boundary can expose a secret.
final RegExp nip46PairingUrlPattern = RegExp(
  r'''(")(?:nostrconnect|bunker)://(?=[^\s'"`<>)}\]])'''
  r'''(?:\\[^\r\n]|[^"\\\r\n])*(?=")|'''
  r'''(?:nostrconnect|bunker)://[^\s'"`<>)}\]][^\r\n]*''',
  caseSensitive: false,
);

final _mayCarryNip46PairingUrl = RegExp(
  '(?:nostrconnect|bunker)://',
  caseSensitive: false,
);

/// [text] with every NIP-46 `nostrconnect://` and `bunker://` URI replaced by
/// [redactedNostrPrivateKey].
String redactNip46PairingUrls(String text) {
  if (!_mayCarryNip46PairingUrl.hasMatch(text)) return text;
  return text.replaceAllMapped(
    nip46PairingUrlPattern,
    (match) => '${match[1] ?? ''}$redactedNostrPrivateKey',
  );
}

/// [text] with every secret the log sink knows removed: NIP-46 pairing URIs,
/// Nostr private keys, DM push tickets, and the values a failed database
/// statement bound.
///
/// [redactNip46PairingUrls] runs before [redactNostrPrivateKeys] so a pairing
/// URI carrying an embedded `nsec1` / `ncryptsec1` is redacted as a single URI
/// rather than split at `[REDACTED]`'s brackets before `&secret=`.
///
/// The log sink applies this to every message, error and stack trace, and
/// the crash-report sanitizer builds on it.
String redactLogSecrets(String text) => _redactSqliteBoundValues(
  redactDmPushTickets(redactNostrPrivateKeys(redactNip46PairingUrls(text))),
);
