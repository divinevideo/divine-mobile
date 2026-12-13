// ABOUTME: Codecs for NIP-60 (17375/7375/7376) and NIP-61 (10019/9321) events.
// ABOUTME: Enforces D7/D10/D11 rules and Vectors 1, 2, 3, and 9 parity.

import 'dart:convert';

import 'package:cashu_client/cashu_client.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:wallet_repository/src/models/wallet_models.dart';

/// Maximum proofs stored in a single NIP-60 kind `7375` event (Decision D10).
const int kMaxProofsPerTokenEvent = 64;

/// Parsed plaintext of a NIP-60 kind `17375` wallet metadata event (Vector 1).
@immutable
class WalletMetadataPayload extends Equatable {
  /// Creates a [WalletMetadataPayload].
  const WalletMetadataPayload({
    required this.privkeyHex,
    required this.mints,
  });

  /// 64-char lowercase hex wallet P2PK private key.
  final String privkeyHex;

  /// Normalized mint URLs (deduplicated, order preserved).
  final List<String> mints;

  @override
  List<Object?> get props => [privkeyHex, mints];
}

/// Encodes [WalletMetadataPayload] to canonical NIP-60 `17375` plaintext JSON.
String encodeWalletMetadataPlaintext(WalletMetadataPayload payload) {
  final normalizedPriv = payload.privkeyHex.trim().toLowerCase();
  if (normalizedPriv.length != 64 || !isValidHex(normalizedPriv)) {
    throw const FormatException('Wallet privkey must be 64-char lowercase hex');
  }
  final tags = <List<String>>[
    <String>['privkey', normalizedPriv],
    for (final mint in payload.mints) <String>['mint', normalizeMintUrl(mint)],
  ];
  return jsonEncode(tags);
}

/// Decodes NIP-60 `17375` decrypted plaintext JSON (`[["privkey",...], ...]`).
WalletMetadataPayload decodeWalletMetadataPlaintext(
  String plaintext, {
  bool allowInsecureLocalhost = false,
}) {
  final raw = jsonDecode(plaintext);
  if (raw is! List) {
    throw const FormatException('NIP-60 17375 plaintext must be a JSON array');
  }
  String? privkey;
  final mints = <String>[];
  final seenMints = <String>{};
  for (final item in raw) {
    if (item is! List || item.length < 2) continue;
    final key = item[0];
    final value = item[1];
    if (key is! String || value is! String) continue;
    if (key == 'privkey') {
      final candidate = value.trim().toLowerCase();
      if (candidate.length == 64 && isValidHex(candidate)) {
        privkey = candidate;
      }
    } else if (key == 'mint') {
      try {
        final normalized = normalizeMintUrl(
          value,
          allowInsecureLocalhost: allowInsecureLocalhost,
        );
        if (seenMints.add(normalized)) {
          mints.add(normalized);
        }
      } on InvalidMintUrlException {
        // Ignore invalid mint entries while preserving valid wallet state.
      }
    }
  }
  if (privkey == null) {
    throw const FormatException('NIP-60 17375 missing valid privkey entry');
  }
  return WalletMetadataPayload(
    privkeyHex: privkey,
    mints: List<String>.unmodifiable(mints),
  );
}

/// Parsed plaintext of a NIP-60 kind `7375` token proofs event (Vector 2).
@immutable
class WalletTokenPayload extends Equatable {
  /// Creates a [WalletTokenPayload].
  const WalletTokenPayload({
    required this.mintUrl,
    required this.unit,
    required this.proofs,
    this.deletedEventIds = const <String>[],
  });

  /// Normalized mint URL.
  final String mintUrl;

  /// Cashu unit (`sat`, etc.).
  final String unit;

  /// Deduplicated proofs in this event (full keyset IDs, unknown fields kept).
  final List<CashuProof> proofs;

  /// Superseded `7375` event IDs (`del`).
  final List<String> deletedEventIds;

  /// Sum of proof amounts.
  int get totalAmount => proofs.fold<int>(0, (sum, p) => sum + p.amount);

  @override
  List<Object?> get props => [mintUrl, unit, proofs, deletedEventIds];
}

/// Encodes [WalletTokenPayload] into one or more NIP-60 `7375` plaintext JSON
/// strings, chunking proofs at [kMaxProofsPerTokenEvent] (Decision D10).
///
/// Only the first chunk carries [WalletTokenPayload.deletedEventIds].
List<String> encodeWalletTokenPlaintexts(
  WalletTokenPayload payload, {
  bool allowInsecureLocalhost = false,
}) {
  final normalizedMint = normalizeMintUrl(
    payload.mintUrl,
    allowInsecureLocalhost: allowInsecureLocalhost,
  );
  final normalizedUnit = payload.unit.trim().toLowerCase();
  final deduped = deduplicateProofsBySecret(payload.proofs);
  if (deduped.isEmpty) {
    throw const FormatException('Cannot encode empty NIP-60 7375 token event');
  }

  final chunks = <String>[];
  for (var i = 0; i < deduped.length; i += kMaxProofsPerTokenEvent) {
    final end = (i + kMaxProofsPerTokenEvent < deduped.length)
        ? i + kMaxProofsPerTokenEvent
        : deduped.length;
    final slice = deduped.sublist(i, end);
    final map = <String, dynamic>{
      'mint': normalizedMint,
      'unit': normalizedUnit,
      'proofs': slice.map((p) => p.toEventJson()).toList(),
      if (i == 0 && payload.deletedEventIds.isNotEmpty)
        'del': payload.deletedEventIds,
    };
    chunks.add(jsonEncode(map));
  }
  return List<String>.unmodifiable(chunks);
}

/// Decodes a decrypted NIP-60 kind `7375` plaintext JSON string (Vector 2).
WalletTokenPayload decodeWalletTokenPlaintext(
  String plaintext, {
  bool allowInsecureLocalhost = false,
}) {
  final raw = jsonDecode(plaintext);
  if (raw is! Map<String, dynamic>) {
    throw const FormatException('NIP-60 7375 plaintext must be a JSON object');
  }
  final rawMint = raw['mint'];
  final rawProofs = raw['proofs'];
  if (rawMint is! String || rawProofs is! List) {
    throw const FormatException('NIP-60 7375 requires mint and proofs array');
  }
  final mint = normalizeMintUrl(
    rawMint,
    allowInsecureLocalhost: allowInsecureLocalhost,
  );
  final rawUnit = raw['unit'];
  final unit = rawUnit is String && rawUnit.trim().isNotEmpty
      ? rawUnit.trim().toLowerCase()
      : 'sat';
  final proofs = <CashuProof>[];
  for (final item in rawProofs) {
    if (item is! Map<String, dynamic>) {
      throw const FormatException('NIP-60 7375 proof entry must be an object');
    }
    proofs.add(CashuProof.fromJson(item));
  }
  final del = <String>[];
  final rawDel = raw['del'];
  if (rawDel is List) {
    for (final item in rawDel) {
      if (item is String && item.isNotEmpty) {
        del.add(item);
      }
    }
  }
  return WalletTokenPayload(
    mintUrl: mint,
    unit: unit,
    proofs: deduplicateProofsBySecret(proofs),
    deletedEventIds: List<String>.unmodifiable(del),
  );
}

/// Deduplicates proofs by exact opaque `secret` string (Decision D10).
List<CashuProof> deduplicateProofsBySecret(Iterable<CashuProof> proofs) {
  final seen = <String>{};
  final unique = <CashuProof>[];
  for (final proof in proofs) {
    if (seen.add(proof.secret)) {
      unique.add(proof);
    }
  }
  return List<CashuProof>.unmodifiable(unique);
}

/// Encodes encrypted plaintext JSON for a NIP-60 kind `7376` spending history
/// event.
String encodeWalletHistoryPlaintext({
  required WalletHistoryDirection direction,
  required int amount,
  required String unit,
  List<String> createdEventIds = const <String>[],
  List<String> destroyedEventIds = const <String>[],
  String? mintUrl,
  String? memo,
}) {
  final tags = <List<String>>[
    <String>['direction', direction.wireValue],
    <String>['amount', amount.toString()],
    <String>['unit', unit.toLowerCase()],
    for (final id in createdEventIds) <String>['e', id, '', 'created'],
    for (final id in destroyedEventIds) <String>['e', id, '', 'destroyed'],
    if (mintUrl != null && mintUrl.isNotEmpty) <String>['mint', mintUrl],
    if (memo != null && memo.isNotEmpty) <String>['memo', memo],
  ];
  return jsonEncode(tags);
}

/// Builds the unencrypted tags for a NIP-60 `7376` Nutzap redemption record.
List<List<String>> buildRedeemedHistoryTags({
  required String nutzapEventId,
  required String relayUrl,
  required String senderPubkey,
}) => <List<String>>[
  <String>['e', nutzapEventId, relayUrl, 'redeemed'],
  <String>['p', senderPubkey.toLowerCase()],
];

/// Decodes a decrypted NIP-60 kind `7376` history event into a
/// [WalletHistoryEntry], or returns `null` if required fields are missing.
WalletHistoryEntry? decodeWalletHistoryEvent({
  required Event event,
  required String decryptedPlaintext,
}) {
  final raw = jsonDecode(decryptedPlaintext);
  if (raw is! List) return null;

  WalletHistoryDirection? direction;
  int? amount;
  var unit = 'sat';
  String? mintUrl;
  String? memo;

  for (final item in raw) {
    if (item is! List || item.length < 2) continue;
    final key = item[0];
    final val = item[1];
    if (key is! String || val is! String) continue;
    if (key == 'direction') {
      direction = WalletHistoryDirection.parse(val);
    } else if (key == 'amount') {
      amount = int.tryParse(val);
    } else if (key == 'unit' && val.trim().isNotEmpty) {
      unit = val.trim().toLowerCase();
    } else if (key == 'mint' && val.trim().isNotEmpty) {
      mintUrl = val.trim();
    } else if (key == 'memo') {
      memo = val;
    }
  }
  if (direction == null || amount == null || amount <= 0) return null;

  String? counterparty;
  String? redeemedNutzapId;
  for (final tag in event.tags) {
    if (tag.length >= 2 && tag[0] == 'p') {
      counterparty = tag[1].toLowerCase();
    } else if (tag.length >= 4 && tag[0] == 'e' && tag[3] == 'redeemed') {
      redeemedNutzapId = tag[1].toLowerCase();
    }
  }

  return WalletHistoryEntry(
    eventId: event.id,
    direction: direction,
    amount: amount,
    unit: unit,
    createdAt: event.createdAt,
    mintUrl: mintUrl,
    counterpartyPubkey: counterparty,
    nutzapEventId: redeemedNutzapId,
    memo: memo,
  );
}

/// Parses a NIP-61 kind `10019` event into [NutzapReceiveInfo], or returns
/// `null` if the event is invalid or lacks a usable pubkey/mint (Vector 3).
NutzapReceiveInfo? parseNutzapReceiveInfo(
  Event event, {
  bool allowInsecureLocalhost = false,
}) {
  if (event.kind != WalletKind.nutzapInfo) return null;
  if (!event.isValid || !(event.hasVerifiedSignature || event.isSigned)) {
    return null;
  }

  String? rawPubkey;
  final mints = <NutzapMintEntry>[];
  final seenNormalizedMints = <String>{};
  final relays = <String>[];
  final seenRelays = <String>{};

  for (final tag in event.tags) {
    if (tag.length < 2) continue;
    final name = tag[0];
    if (name == 'pubkey') {
      rawPubkey = tag[1];
    } else if (name == 'mint') {
      final rawUrl = tag[1];
      try {
        final normalized = normalizeMintUrl(
          rawUrl,
          allowInsecureLocalhost: allowInsecureLocalhost,
        );
        final units = tag.length > 2
            ? tag
                  .sublist(2)
                  .where((u) => u.trim().isNotEmpty)
                  .map((u) => u.trim().toLowerCase())
                  .toList()
            : const <String>['sat'];
        if (units.isNotEmpty && seenNormalizedMints.add(normalized)) {
          mints.add(
            NutzapMintEntry(
              rawUrl: rawUrl,
              normalizedUrl: normalized,
              units: List<String>.unmodifiable(units),
            ),
          );
        }
      } on InvalidMintUrlException {
        // Ignore malformed mint URLs in third-party 10019 events.
      }
    } else if (name == 'relay') {
      final relayUrl = tag[1].trim();
      if (relayUrl.startsWith('wss://') && seenRelays.add(relayUrl)) {
        relays.add(relayUrl);
      }
    }
  }

  if (rawPubkey == null || mints.isEmpty) return null;
  final String lockPubkey;
  try {
    lockPubkey = normalizeP2pkLockPubkey(rawPubkey);
  } on CashuP2pkException {
    return null;
  }

  return NutzapReceiveInfo(
    pubkeyXOnly: lockPubkey.substring(2),
    lockPubkey: lockPubkey,
    mints: List<NutzapMintEntry>.unmodifiable(mints),
    relays: List<String>.unmodifiable(relays),
  );
}

/// Builds tags for a NIP-61 kind `10019` event.
///
/// Publishes the 64-char lowercase x-only wallet pubkey (Decision D7) and
/// preserves any existing valid third-party mints unless explicitly removed.
List<List<String>> buildNutzapInfoTags({
  required String walletPubkeyXOnly,
  required List<String> mintUrls,
  required List<String> relayUrls,
  bool allowInsecureLocalhost = false,
}) {
  final xOnly = normalizeXOnlyPubkey(walletPubkeyXOnly);
  final seenRelays = <String>{};
  final seenMints = <String>{};
  final tags = <List<String>>[];

  for (final relay in relayUrls) {
    final trimmed = relay.trim();
    if (trimmed.isNotEmpty && seenRelays.add(trimmed)) {
      tags.add(<String>['relay', trimmed]);
    }
  }
  for (final mint in mintUrls) {
    final normalized = normalizeMintUrl(
      mint,
      allowInsecureLocalhost: allowInsecureLocalhost,
    );
    if (seenMints.add(normalized)) {
      tags.add(<String>['mint', normalized, 'sat']);
    }
  }
  tags.add(<String>['pubkey', xOnly]);
  return tags;
}

/// Parsed structure of an incoming NIP-61 kind `9321` Nutzap event (Vector 9).
@immutable
class ParsedNutzapEvent extends Equatable {
  /// Creates a [ParsedNutzapEvent].
  const ParsedNutzapEvent({
    required this.event,
    required this.recipientPubkey,
    required this.rawMintUrl,
    required this.normalizedMintUrl,
    required this.unit,
    required this.proofs,
    this.targetEventId,
    this.targetAddress,
    this.targetKind,
  });

  /// Original verified Nostr event.
  final Event event;

  /// Recipient Nostr pubkey from `p` tag.
  final String recipientPubkey;

  /// Verbatim `u` tag value.
  final String rawMintUrl;

  /// Normalized mint URL.
  final String normalizedMintUrl;

  /// Unit (`sat` when omitted).
  final String unit;

  /// Parsed proofs from `proof` tags.
  final List<CashuProof> proofs;

  /// Optional target event ID (`e` tag).
  final String? targetEventId;

  /// Optional target addressable coordinate (`a` tag).
  final String? targetAddress;

  /// Optional target kind (`k` tag).
  final int? targetKind;

  /// Sum of proof amounts in [unit].
  int get totalAmount => proofs.fold<int>(0, (sum, p) => sum + p.amount);

  @override
  List<Object?> get props => [
    event.id,
    recipientPubkey,
    rawMintUrl,
    normalizedMintUrl,
    unit,
    proofs,
    targetEventId,
    targetAddress,
    targetKind,
  ];
}

/// Parses and validates the structural envelope + NIP-01 ID/signature of a
/// NIP-61 kind `9321` Nutzap event (Vector 9).
ParsedNutzapEvent? parseNutzapEvent(
  Event event, {
  bool allowInsecureLocalhost = false,
}) {
  if (event.kind != WalletKind.nutzap) return null;
  if (!event.isValid || !(event.hasVerifiedSignature || event.isSigned)) {
    return null;
  }

  String? rawMint;
  String? recipient;
  var unit = 'sat';
  String? targetEventId;
  String? targetAddress;
  int? targetKind;
  final proofs = <CashuProof>[];

  for (final tag in event.tags) {
    if (tag.length < 2) continue;
    switch (tag[0]) {
      case 'u':
        rawMint = tag[1];
      case 'unit':
        if (tag[1].trim().isNotEmpty) unit = tag[1].trim().toLowerCase();
      case 'p':
        recipient = tag[1].trim().toLowerCase();
      case 'e':
        targetEventId ??= tag[1].trim().toLowerCase();
      case 'a':
        targetAddress ??= tag[1].trim();
      case 'k':
        targetKind ??= int.tryParse(tag[1].trim());
      case 'proof':
        try {
          final decoded = jsonDecode(tag[1]);
          if (decoded is! Map<String, dynamic>) return null;
          proofs.add(CashuProof.fromJson(decoded));
        } on Object {
          return null;
        }
    }
  }

  if (rawMint == null || recipient == null || proofs.isEmpty) return null;
  if (recipient.length != 64 || !isValidHex(recipient)) return null;

  final String normalizedMint;
  try {
    normalizedMint = normalizeMintUrl(
      rawMint,
      allowInsecureLocalhost: allowInsecureLocalhost,
    );
  } on InvalidMintUrlException {
    return null;
  }

  return ParsedNutzapEvent(
    event: event,
    recipientPubkey: recipient,
    rawMintUrl: rawMint,
    normalizedMintUrl: normalizedMint,
    unit: unit,
    proofs: List<CashuProof>.unmodifiable(proofs),
    targetEventId: targetEventId,
    targetAddress: targetAddress,
    targetKind: targetKind,
  );
}

/// Builds tags for an outgoing NIP-61 kind `9321` Nutzap event (Vector 9).
///
/// Echoes [recipientMintRawUrl] verbatim in the `u` tag, encodes each proof
/// via [CashuProof.toEventJson] (preserving `dleq` and `r`), and includes
/// `e`, `a`, `k`, and `p` tags when targeting a kind `34236` video.
List<List<String>> buildNutzapTags({
  required List<CashuProof> lockedProofs,
  required String recipientMintRawUrl,
  required String recipientPubkey,
  required String relayHint,
  String unit = 'sat',
  String? videoEventId,
  String? videoAddressableCoord,
  int? videoKind,
}) {
  if (lockedProofs.isEmpty) {
    throw ArgumentError.value(
      lockedProofs,
      'lockedProofs',
      'Must not be empty',
    );
  }
  final tags = <List<String>>[
    for (final proof in lockedProofs)
      <String>['proof', jsonEncode(proof.toEventJson())],
    <String>['unit', unit.toLowerCase()],
    <String>['u', recipientMintRawUrl],
    if (videoEventId != null && videoEventId.isNotEmpty)
      <String>['e', videoEventId.toLowerCase(), relayHint],
    if (videoAddressableCoord != null && videoAddressableCoord.isNotEmpty)
      <String>['a', videoAddressableCoord, relayHint],
    if (videoKind != null) <String>['k', videoKind.toString()],
    <String>['p', recipientPubkey.toLowerCase()],
  ];
  return tags;
}

/// Verifies a parsed kind `9321` Nutzap against all four Decision D11 checks
/// plus the Phase 1 privacy allowlist:
///
/// 1. Recipient's `10019` lists the Nutzap's normalized mint for its unit.
/// 2. Mint is in [allowedMintUrls] (default mints + viewer's own wallet mints)
///    so verifying DLEQ never leaks viewing activity to arbitrary hosts.
/// 3. Every proof's P2PK lock x-only pubkey matches
///    `recipientInfo.pubkeyXOnly`, has no unsupported NUT-11 constraints, has
///    a valid NUT-12 DLEQ proof verified against [mintKeysetsById], and has a
///    `secret` not in [seenSecrets].
///
/// Returns a [VerifiedZapReceipt] and adds counted secrets to [seenSecrets] if
/// valid, or returns `null` if any check fails.
VerifiedZapReceipt? verifyCountedNutzap({
  required ParsedNutzapEvent nutzap,
  required NutzapReceiveInfo recipientInfo,
  required Set<String> allowedMintUrls,
  required Map<String, CashuKeysetKeys> mintKeysetsById,
  required Set<String> seenSecrets,
}) {
  if (nutzap.unit != 'sat') return null;
  if (recipientInfo.findMint(nutzap.normalizedMintUrl, unit: nutzap.unit) ==
      null) {
    return null;
  }
  if (!allowedMintUrls.contains(nutzap.normalizedMintUrl)) {
    return null;
  }

  final localSecrets = <String>{};
  var totalSats = 0;

  for (final proof in nutzap.proofs) {
    if (seenSecrets.contains(proof.secret) || !localSecrets.add(proof.secret)) {
      return null;
    }
    final condition = parseP2pkSecret(proof.secret);
    if (condition == null || condition.hasUnsupportedConstraints) return null;
    if (normalizeXOnlyPubkey(condition.lockPubkey) !=
        recipientInfo.pubkeyXOnly) {
      return null;
    }
    final keyset = mintKeysetsById[proof.id.toLowerCase()];
    if (keyset == null) return null;
    final mintPubkey = keyset.keys[proof.amount];
    if (mintPubkey == null) return null;
    if (!verifyDleqOnProof(proof: proof, mintPublicKeyHex: mintPubkey)) {
      return null;
    }
    totalSats += proof.amount;
  }

  if (totalSats <= 0) return null;
  seenSecrets.addAll(localSecrets);

  return VerifiedZapReceipt(
    eventId: nutzap.event.id,
    rail: ZapRail.nutzap,
    senderPubkey: nutzap.event.pubkey,
    recipientPubkey: nutzap.recipientPubkey,
    amountSats: totalSats,
    createdAt: nutzap.event.createdAt,
    comment: nutzap.event.content,
    mintUrl: nutzap.normalizedMintUrl,
    targetEventId: nutzap.targetEventId,
    targetAddress: nutzap.targetAddress,
  );
}

/// Parses read and write relay URLs from a NIP-65 kind `10002` event.
({List<String> readRelays, List<String> writeRelays}) parseNip65Relays(
  Event event,
) {
  if (event.kind != WalletKind.relayList) {
    return (readRelays: const <String>[], writeRelays: const <String>[]);
  }
  final read = <String>[];
  final write = <String>[];
  final seenRead = <String>{};
  final seenWrite = <String>{};
  for (final tag in event.tags) {
    if (tag.length < 2 || tag[0] != 'r') continue;
    final url = tag[1].trim();
    if (!url.startsWith('wss://')) continue;
    final marker = tag.length >= 3 ? tag[2].trim().toLowerCase() : '';
    if (marker.isEmpty || marker == 'read') {
      if (seenRead.add(url)) read.add(url);
    }
    if (marker.isEmpty || marker == 'write') {
      if (seenWrite.add(url)) write.add(url);
    }
  }
  return (
    readRelays: List<String>.unmodifiable(read),
    writeRelays: List<String>.unmodifiable(write),
  );
}
