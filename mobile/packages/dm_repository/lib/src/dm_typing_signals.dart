// ABOUTME: Pure typing-signal pieces for NIP-17 DMs (#11817, #11819): the
// ABOUTME: constants, the injected share policy, the `["signals","typing"]`
// ABOUTME: marker, the sender's timing and rumor, and the receiver's validator.

import 'package:nostr_sdk/event.dart';

/// Tag name of the signals marker inside a kind-14 or kind-15 rumor.
const String dmSignalsTagName = 'signals';

/// The only signal value this client writes.
const String dmSignalsTypingValue = 'typing';

/// The most values a `signals` tag may list for its marker to count.
const int dmSignalsMaxValues = 8;

/// The longest a single `signals` value may be for the marker to count.
const int dmSignalsMaxValueLength = 32;

/// Rumor kind of an ephemeral typing signal.
const int dmTypingRumorKind = 23311;

/// How far in the past an accepted typing signal may be dated: one minute,
/// so a signal never shows "Typing…" long after the peer stopped.
const Duration dmTypingMaxAge = Duration(seconds: 60);

/// How far in the future an accepted typing signal may be dated.
const Duration dmTypingMaxFutureSkew = Duration(seconds: 60);

/// How long the typing indicator shows after an accepted signal: a little
/// over [dmTypingSendInterval], so a steady typist's next signal lands before
/// the indicator drops.
const Duration dmTypingIndicatorDuration = Duration(seconds: 35);

/// The least time between two typing signals to the same peer.
const Duration dmTypingSendInterval = Duration(seconds: 30);

/// How long a typing signal may take to be sealed and written to a relay,
/// counted from when it is dated, once the person's inbox is known. Past
/// that it is dropped, so a signal never goes out long after it was dated.
const Duration dmTypingMaxPublishDelay = Duration(seconds: 30);

/// How long the sender keeps the answer to a person's inbox lookup before it
/// asks again, so typing does not read their kind-10050 on every signal.
const Duration dmTypingInboxMemory = Duration(minutes: 10);

/// How many typing wraps one open chat opens in a row before it waits for
/// [dmTypingDecryptRefill].
const int dmTypingDecryptBurst = 3;

/// How long one open chat waits before it opens one more typing wrap, once
/// [dmTypingDecryptBurst] is spent. Wraps over that budget are not opened.
const Duration dmTypingDecryptRefill = Duration(seconds: 2);

/// How long an open chat remembers a typing wrap it opened. A relay can keep
/// ephemeral events for minutes (strfry's default is five) and replays them to
/// every new REQ, so this outlasts [dmTypingMaxAge].
const Duration dmTypingOpenedWrapMemory = Duration(seconds: 300);

/// Injected decisions that gate the typing marker and the typing read.
///
/// The DM package cannot reach app state, so the app supplies the answers.
/// Each is consulted when a rumor is built and when a read opens.
class DmTypingPolicy {
  /// Creates a policy from the three app-owned decisions.
  const DmTypingPolicy({
    required this.sharesTyping,
    required this.isOfficialAccount,
    required this.isRestricted,
  });

  /// Whether the account `ownerPubkey` opted in to share typing.
  final bool Function(String ownerPubkey) sharesTyping;

  /// Whether `pubkey` is a moderation or official account.
  final bool Function(String pubkey) isOfficialAccount;

  /// Whether the signed-in account is a protected minor (DM-restricted).
  final bool Function() isRestricted;

  /// The default policy: sharing is always off.
  ///
  /// Not `const` because function literals are not const-constructible here.
  static final DmTypingPolicy off = DmTypingPolicy(
    sharesTyping: (_) => false,
    isOfficialAccount: (_) => false,
    isRestricted: () => false,
  );
}

/// The tags to add to an outgoing rumor addressed to [recipientPubkeys].
///
/// Returns `[['signals', 'typing']]` only when the owner shares typing, is
/// not restricted, and at least one recipient other than the owner exists and
/// none of the recipients is an official account. Otherwise returns an empty
/// list. Both results are unmodifiable.
List<List<String>> dmSignalsMarkerTags({
  required DmTypingPolicy policy,
  required String ownerPubkey,
  required Iterable<String> recipientPubkeys,
}) {
  if (!policy.sharesTyping(ownerPubkey) || policy.isRestricted()) {
    return const [];
  }
  final recipients = recipientPubkeys.where((pubkey) => pubkey != ownerPubkey);
  if (recipients.isEmpty || recipients.any(policy.isOfficialAccount)) {
    return const [];
  }
  return const [
    [dmSignalsTagName, dmSignalsTypingValue],
  ];
}

/// Whether a stored message's decoded `tags_json` carries the typing marker.
///
/// True only for exactly one `signals` tag whose values are all strings, at
/// most [dmSignalsMaxValues] of them, each at most [dmSignalsMaxValueLength]
/// UTF-16 code units long (Dart `String.length`), and one of them is
/// [dmSignalsTypingValue]. Anything else, including
/// a value that is not a list of tags, is false. Never throws.
bool dmSignalsListTyping(Object? tags) {
  if (tags is! List) return false;
  final signalsTags = tags.whereType<List<dynamic>>().where(
    (tag) => tag.isNotEmpty && tag.first == dmSignalsTagName,
  );
  if (signalsTags.length != 1) return false;
  final values = signalsTags.single.skip(1).toList();
  return values.length <= dmSignalsMaxValues &&
      values.every(
        (value) => value is String && value.length <= dmSignalsMaxValueLength,
      ) &&
      values.contains(dmSignalsTypingValue);
}

/// The `created_at` for the next typing signal to a peer.
///
/// [nowSeconds] unless that is not after [lastSentAtSeconds] or
/// [newestOwnMessageAtSeconds], in which case one second after the later of
/// them: the receiver shows only a signal strictly newer than the previous
/// one, and a signal dated at or before the owner's own message would be read
/// as sent before it.
int dmTypingSignalCreatedAt({
  required int nowSeconds,
  int? lastSentAtSeconds,
  int? newestOwnMessageAtSeconds,
}) {
  var createdAt = nowSeconds;
  if (lastSentAtSeconds != null && lastSentAtSeconds + 1 > createdAt) {
    createdAt = lastSentAtSeconds + 1;
  }
  if (newestOwnMessageAtSeconds != null &&
      newestOwnMessageAtSeconds + 1 > createdAt) {
    createdAt = newestOwnMessageAtSeconds + 1;
  }
  return createdAt;
}

/// The unsigned typing rumor from [ownerPubkey] to [peerPubkey].
///
/// Empty content and exactly one `p` tag naming the lowercased [peerPubkey].
///
/// Throws an [ArgumentError] when [ownerPubkey] is not a valid public key.
Event dmTypingRumor({
  required String ownerPubkey,
  required String peerPubkey,
  required int createdAt,
}) => Event(
  ownerPubkey,
  dmTypingRumorKind,
  [
    ['p', peerPubkey.toLowerCase()],
  ],
  '',
  createdAt: createdAt,
);

/// Why a decrypted typing rumor was refused.
enum TypingSignalRejection {
  /// The rumor kind is not [dmTypingRumorKind].
  wrongRumorKind,

  /// The rumor author is not the open chat's peer.
  notFromPeer,

  /// The `p` tags are not exactly one, naming the owner.
  wrongRecipients,

  /// `created_at` is more than [dmTypingMaxAge] before now, or unreadable.
  tooOld,

  /// `created_at` is more than [dmTypingMaxFutureSkew] after now.
  fromTheFuture,

  /// Not strictly newer than the last accepted signal from the peer.
  notNewer,
}

/// Applies the rumor-level checks to a decrypted typing signal.
///
/// Returns `null` when the signal is acceptable. Tags other than `p` are
/// ignored. Malformed fields reject as the nearest reason and never throw.
/// [nowSeconds] is supplied by the caller so the check is pure.
TypingSignalRejection? rejectTypingRumor({
  required Map<String, dynamic> rumorJson,
  required String ownerPubkey,
  required String peerPubkey,
  required int nowSeconds,
  int? lastAcceptedAtSeconds,
}) {
  if (rumorJson['kind'] != dmTypingRumorKind) {
    return TypingSignalRejection.wrongRumorKind;
  }
  if (rumorJson['pubkey'] != peerPubkey) {
    return TypingSignalRejection.notFromPeer;
  }
  if (!_namesOnlyOwner(rumorJson['tags'], ownerPubkey)) {
    return TypingSignalRejection.wrongRecipients;
  }
  final createdAt = rumorJson['created_at'];
  if (createdAt is! int || createdAt < nowSeconds - dmTypingMaxAge.inSeconds) {
    return TypingSignalRejection.tooOld;
  }
  if (createdAt > nowSeconds + dmTypingMaxFutureSkew.inSeconds) {
    return TypingSignalRejection.fromTheFuture;
  }
  if (lastAcceptedAtSeconds != null && createdAt <= lastAcceptedAtSeconds) {
    return TypingSignalRejection.notNewer;
  }
  return null;
}

bool _namesOnlyOwner(Object? tags, String ownerPubkey) {
  if (tags is! List) return false;
  final pTags = tags.whereType<List<dynamic>>().where(
    (tag) => tag.isNotEmpty && tag.first == 'p',
  );
  return pTags.length == 1 &&
      pTags.single.length > 1 &&
      pTags.single[1] == ownerPubkey;
}
