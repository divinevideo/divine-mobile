// ABOUTME: NUT-10/NUT-11 P2PK locking, matching, and BIP-340 witness signing.
// ABOUTME: Implements D7 odd-Y x-only matching and opaque secret hashing.

import 'dart:convert';

import 'package:bip340/bip340.dart' as bip340;
import 'package:cashu_client/src/crypto/hex_utils.dart';
import 'package:cashu_client/src/crypto/secp256k1_utils.dart';
import 'package:cashu_client/src/exceptions/cashu_exception.dart';
import 'package:cashu_client/src/models/cashu_proof.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// Parsed view of a NUT-10/NUT-11 `["P2PK", {...}]` secret.
///
/// Only use this for inspecting spending conditions; never re-serialize it to
/// replace the original opaque [CashuProof.secret] string.
@immutable
class P2pkSecretCondition extends Equatable {
  /// Creates a [P2pkSecretCondition].
  const P2pkSecretCondition({
    required this.nonce,
    required this.lockPubkey,
    this.extraPubkeys = const <String>[],
    this.sigAll = false,
    this.requiredSignatures = 1,
    this.hasLocktime = false,
    this.hasRefund = false,
  });

  /// Random hex nonce inside the P2PK secret.
  final String nonce;

  /// Primary lock pubkey from the `data` field (normalized 66-char compressed
  /// hex when valid).
  final String lockPubkey;

  /// Optional additional pubkeys from `["pubkeys", ...]` tags.
  final List<String> extraPubkeys;

  /// Whether `["sigflag", "SIG_ALL"]` is set.
  final bool sigAll;

  /// Signature threshold declared by `["n_sigs", ...]` (defaults to `1`).
  final int requiredSignatures;

  /// Whether a `["locktime", ...]` tag is present.
  final bool hasLocktime;

  /// Whether a `["refund", ...]` tag is present.
  final bool hasRefund;

  /// Whether this condition uses NUT-11 constraints not supported in v1
  /// (`SIG_ALL`, `n_sigs > 1`, `locktime`, or `refund`).
  bool get hasUnsupportedConstraints =>
      sigAll || requiredSignatures > 1 || hasLocktime || hasRefund;

  /// All normalized 64-char x-only pubkeys permitted to sign this lock.
  Set<String> get xOnlyLockPubkeys => <String>{
    normalizeXOnlyPubkey(lockPubkey),
    for (final pub in extraPubkeys) normalizeXOnlyPubkey(pub),
  };

  @override
  List<Object?> get props => [
    nonce,
    lockPubkey,
    extraPubkeys,
    sigAll,
    requiredSignatures,
    hasLocktime,
    hasRefund,
  ];
}

/// Normalizes a recipient P2PK pubkey to a valid 66-char lowercase compressed
/// secp256k1 hex key (`02...` or `03...`) per NIP-61 and NUT-11 (Vector 3):
///
/// - 64-char x-only hex -> lowercased and prefixed with `"02"`.
/// - 66-char compressed hex starting with `"02"` or `"03"` -> lowercased.
/// - Any other length, prefix (e.g. `"04"`), non-hex, or off-curve point ->
///   throws [CashuP2pkException].
String normalizeP2pkLockPubkey(String pubkey) {
  final lower = pubkey.trim().toLowerCase();
  if (!isValidHex(lower)) {
    throw const CashuP2pkException(
      'Invalid P2PK pubkey: expected 32-byte x-only or 33-byte compressed hex',
    );
  }
  final String compressed;
  if (lower.length == 64) {
    compressed = '02$lower';
  } else if (lower.length == 66 &&
      (lower.startsWith('02') || lower.startsWith('03'))) {
    compressed = lower;
  } else {
    throw const CashuP2pkException(
      'Invalid P2PK pubkey: expected 33-byte compressed (02/03) or '
      '32-byte x-only hex',
    );
  }

  // Verify the compressed key is a valid point on secp256k1.
  try {
    decodeSecp256k1PointHex(compressed);
  } on FormatException catch (error) {
    throw CashuP2pkException('P2PK pubkey is not on secp256k1', error);
  }
  return compressed;
}

/// Normalizes a 64-char x-only or 66-char compressed (`02`/`03`) pubkey to its
/// 64-char lowercase x-only representation for parity-independent matching
/// (Decision D7).
String normalizeXOnlyPubkey(String pubkey) =>
    normalizeP2pkLockPubkey(pubkey).substring(2);

/// Builds a canonical NUT-10/NUT-11 P2PK secret string:
/// `["P2PK",{"nonce":"<64-char hex>","data":"<66-char compressed hex>"}]`.
///
/// Validates and normalizes [lockPubkey] before constructing the secret.
String createP2pkSecret(String lockPubkey, {String? nonceHex}) {
  final normalizedPubkey = normalizeP2pkLockPubkey(lockPubkey);
  final String nonce;
  if (nonceHex != null) {
    if (!isValidHex(nonceHex)) {
      throw const CashuP2pkException('P2PK nonce must be hexadecimal');
    }
    nonce = nonceHex.toLowerCase();
  } else {
    nonce = randomHex(32);
  }
  return jsonEncode(<dynamic>[
    'P2PK',
    <String, dynamic>{
      'nonce': nonce,
      'data': normalizedPubkey,
    },
  ]);
}

const _p2pkTags = <String>{
  'sigflag',
  'pubkeys',
  'n_sigs',
  'locktime',
  'refund',
  'n_sigs_refund',
};

/// Parses a copy of [secret] to inspect NUT-11 P2PK spending conditions.
///
/// Returns `null` when [secret] is not a JSON `["P2PK", {...}]` spending
/// condition. Throws [CashuP2pkException] if it declares `"P2PK"` but is
/// malformed or contains an invalid lock pubkey.
P2pkSecretCondition? parseP2pkSecret(String secret) {
  final dynamic decoded;
  try {
    decoded = jsonDecode(secret);
  } on FormatException {
    return null;
  }
  if (decoded is! List || decoded.length != 2 || decoded[0] != 'P2PK') {
    return null;
  }
  final payload = decoded[1];
  if (payload is! Map<String, dynamic>) {
    throw const CashuP2pkException('P2PK secret payload must be a JSON object');
  }
  final nonce = payload['nonce'];
  final data = payload['data'];
  if (nonce is! String || data is! String) {
    throw const CashuP2pkException(
      'P2PK secret requires string nonce and string data',
    );
  }
  final normalizedData = normalizeP2pkLockPubkey(data);

  final extraPubkeys = <String>[];
  final xOnlyKeys = <String>{normalizedData.substring(2)};
  final seenTags = <String>{};
  var sigAll = false;
  var requiredSignatures = 1;
  final rawTags = payload['tags'];
  if (rawTags != null && rawTags is! List) {
    throw const CashuP2pkException('P2PK tags must be an array');
  }
  if (rawTags is List) {
    for (final rawTag in rawTags) {
      if (rawTag is! List || rawTag.isEmpty || rawTag.first is! String) {
        throw const CashuP2pkException('Invalid P2PK tag');
      }
      final tagName = rawTag.first as String;
      if (!_p2pkTags.contains(tagName)) continue;
      if (rawTag.length < 2 || !seenTags.add(tagName)) {
        throw CashuP2pkException(
          'Missing value or duplicate P2PK $tagName tag',
        );
      }

      switch (tagName) {
        case 'pubkeys':
          for (final entry in rawTag.skip(1)) {
            if (entry is! String) {
              throw const CashuP2pkException('Invalid P2PK pubkeys tag value');
            }
            final key = normalizeP2pkLockPubkey(entry);
            if (!xOnlyKeys.add(key.substring(2))) {
              throw const CashuP2pkException('Duplicate P2PK lock pubkey');
            }
            extraPubkeys.add(key);
          }
        case 'sigflag':
          final flag = rawTag[1];
          if (flag != 'SIG_INPUTS' && flag != 'SIG_ALL') {
            throw const CashuP2pkException('Invalid P2PK sigflag tag value');
          }
          sigAll = flag == 'SIG_ALL';
        case 'n_sigs':
          final rawThreshold = rawTag[1];
          final parsed = rawThreshold is int
              ? rawThreshold
              : rawThreshold is String
              ? int.tryParse(rawThreshold, radix: 10)
              : null;
          if (parsed == null || parsed < 1) {
            throw const CashuP2pkException('Invalid P2PK n_sigs tag value');
          }
          requiredSignatures = parsed;
      }
    }
  }
  if (requiredSignatures > xOnlyKeys.length) {
    throw const CashuP2pkException('P2PK n_sigs exceeds the number of keys');
  }
  if (seenTags.contains('n_sigs_refund') && !seenTags.contains('refund')) {
    throw const CashuP2pkException('P2PK n_sigs_refund requires refund keys');
  }

  return P2pkSecretCondition(
    nonce: nonce,
    lockPubkey: normalizedData,
    extraPubkeys: List<String>.unmodifiable(extraPubkeys),
    sigAll: sigAll,
    requiredSignatures: requiredSignatures,
    hasLocktime: seenTags.contains('locktime'),
    hasRefund: seenTags.contains('refund'),
  );
}

/// Returns whether [proof] is P2PK-locked to [privateKeyHex] using D7
/// x-only parity-independent comparison.
///
/// Returns `false` for non-P2PK proofs, malformed secrets, or proofs carrying
/// `p2pk_e` blinded-key locks (out of scope in v1).
bool isProofLockedToPrivateKey(CashuProof proof, String privateKeyHex) {
  if (proof.hasBlindedP2pkKey) return false;
  final P2pkSecretCondition? condition;
  try {
    condition = parseP2pkSecret(proof.secret);
  } on CashuP2pkException {
    return false;
  }
  if (condition == null || condition.hasUnsupportedConstraints) return false;
  final myXOnly = xOnlyPubkeyFromPrivateKey(privateKeyHex);
  return condition.xOnlyLockPubkeys.contains(myXOnly);
}

/// Computes `sha256(utf8(secret))` over the exact opaque bytes of [secret].
String hashP2pkSecret(String secret) => sha256Hex(utf8.encode(secret));

/// Signs a P2PK-locked [proof] using [privateKeyHex] over
/// `sha256(utf8(proof.secret))` with BIP-340 Schnorr (NUT-11).
///
/// Matches key ownership by normalized 64-char x-only hex so odd-Y (`03`)
/// wallet keys sign `02`-locked proofs cleanly (Decision D7). Throws
/// [CashuP2pkException] if the key is not named by the lock or if the proof
/// uses `p2pk_e` (out of scope in v1).
///
/// Optional [auxRandHex] (64 hex chars) enables deterministic vector testing.
CashuProof signP2pkProof(
  CashuProof proof,
  String privateKeyHex, {
  String? auxRandHex,
}) {
  if (proof.hasBlindedP2pkKey) {
    throw const CashuP2pkException(
      'Blinded p2pk_e locks are not supported in v1',
    );
  }
  final condition = parseP2pkSecret(proof.secret);
  if (condition == null) {
    throw const CashuP2pkException('Proof does not contain a P2PK secret');
  }
  if (condition.hasUnsupportedConstraints) {
    throw const CashuP2pkException(
      'SIG_ALL, multisig (n_sigs > 1), locktime, and refund P2PK constraints '
      'are not supported in v1',
    );
  }
  final normalizedPriv = privateKeyHex.toLowerCase();
  parseSecp256k1Scalar(normalizedPriv);
  final signerXOnly = xOnlyPubkeyFromPrivateKey(normalizedPriv);
  if (!condition.xOnlyLockPubkeys.contains(signerXOnly)) {
    throw CashuP2pkException(
      'Signature not required from $signerXOnly for lock '
      '${condition.lockPubkey}',
    );
  }

  final String aux;
  if (auxRandHex != null) {
    if (auxRandHex.length != 64 || !isValidHex(auxRandHex)) {
      throw const CashuP2pkException('auxRandHex must be 64 hex chars');
    }
    aux = auxRandHex.toLowerCase();
  } else {
    aux = randomHex(32);
  }

  final digestHex = hashP2pkSecret(proof.secret);
  final signature = bip340.sign(normalizedPriv, digestHex, aux);

  final existingSignatures = <String>[];
  final existingRaw = proof.witness?['signatures'];
  if (existingRaw is List) {
    for (final entry in existingRaw) {
      if (entry is String) existingSignatures.add(entry);
    }
  }
  existingSignatures.add(signature);

  return proof.copyWith(
    witness: Map<String, dynamic>.unmodifiable(<String, dynamic>{
      ...?proof.witness,
      'signatures': List<String>.unmodifiable(existingSignatures),
    }),
  );
}

/// Verifies that [proof]'s NUT-11 P2PK witness contains a valid BIP-340
/// Schnorr signature over `sha256(utf8(proof.secret))` for its lock pubkey.
bool verifyP2pkWitness(CashuProof proof) {
  if (proof.hasBlindedP2pkKey) return false;
  final P2pkSecretCondition? condition;
  try {
    condition = parseP2pkSecret(proof.secret);
  } on CashuP2pkException {
    return false;
  }
  if (condition == null || condition.hasUnsupportedConstraints) return false;

  final rawSigs = proof.witness?['signatures'];
  if (rawSigs is! List || rawSigs.isEmpty) return false;

  final digestHex = hashP2pkSecret(proof.secret);
  final validPubkeys = condition.xOnlyLockPubkeys;

  for (final rawSig in rawSigs) {
    if (rawSig is! String || rawSig.length != 128 || !isValidHex(rawSig)) {
      continue;
    }
    final sigLower = rawSig.toLowerCase();
    for (final xOnlyPubkey in validPubkeys) {
      if (bip340.verify(xOnlyPubkey, digestHex, sigLower)) {
        return true;
      }
    }
  }
  return false;
}
