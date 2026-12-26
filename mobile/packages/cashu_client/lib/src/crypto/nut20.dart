// ABOUTME: NUT-20 mint-quote BIP-340 Schnorr signing and verification.
// ABOUTME: Matches deployed cashu-ts@4.14.1 and cdk-mintd/0.18.7 layout.

import 'dart:convert';
import 'dart:typed_data';

import 'package:bip340/bip340.dart' as bip340;
import 'package:cashu_client/src/crypto/hex_utils.dart';
import 'package:cashu_client/src/crypto/p2pk.dart';
import 'package:cashu_client/src/exceptions/cashu_exception.dart';
import 'package:cashu_client/src/models/blinded_message.dart';

/// Builds the NUT-20 UTF-8 signing message for [quoteId] and [outputs]:
/// `utf8(quoteId || B_0_hex || B_1_hex || ...)` in request order, using
/// lowercase compressed hex for each output's `B_` (Vector 10).
///
/// NOTE: Deployed `@cashu/cashu-ts@4.14.1` and `cdk-mintd/0.18.7` sign this
/// concatenation layout (not the newer `Cashu_MintQuoteSig_v1` spec draft).
Uint8List buildNut20MintQuoteMessage({
  required String quoteId,
  required List<BlindedMessage> outputs,
}) {
  if (quoteId.isEmpty) {
    throw const CashuP2pkException('NUT-20 quoteId must not be empty');
  }
  if (outputs.isEmpty) {
    throw const CashuP2pkException('NUT-20 outputs must not be empty');
  }
  final buffer = StringBuffer(quoteId);
  for (final output in outputs) {
    final bPrime = output.b_.trim().toLowerCase();
    if (bPrime.length != 66 ||
        !isValidHex(bPrime) ||
        (!bPrime.startsWith('02') && !bPrime.startsWith('03'))) {
      throw const CashuP2pkException(
        'NUT-20 output B_ must be 33-byte compressed hex',
      );
    }
    buffer.write(bPrime);
  }
  return Uint8List.fromList(utf8.encode(buffer.toString()));
}

/// Computes `sha256(buildNut20MintQuoteMessage(...))` as 64-char lowercase hex
/// (Vector 10).
String computeNut20MintQuoteDigest({
  required String quoteId,
  required List<BlindedMessage> outputs,
}) {
  final message = buildNut20MintQuoteMessage(
    quoteId: quoteId,
    outputs: outputs,
  );
  return bytesToHex(sha256Bytes(message));
}

/// Signs a NUT-20 locked mint request (`POST /v1/mint/bolt11`) with
/// [privateKeyHex], returning a 128-char lowercase BIP-340 Schnorr signature.
///
/// If [expectedLockPubkey] is provided (64-char x-only or 66-char `02`/`03`
/// compressed hex), verifies that [privateKeyHex] matches that key by x-only
/// comparison before signing.
///
/// [auxRandHex] is optional 64-char hex auxiliary randomness (for deterministic
/// test vectors such as Vector 10); when omitted, 32 cryptographically secure
/// random bytes are generated.
String signNut20MintQuote({
  required String quoteId,
  required List<BlindedMessage> outputs,
  required String privateKeyHex,
  String? expectedLockPubkey,
  String? auxRandHex,
}) {
  final normalizedPriv = privateKeyHex.trim().toLowerCase();
  if (normalizedPriv.length != 64 || !isValidHex(normalizedPriv)) {
    throw const CashuP2pkException('Private key must be 32-byte hex');
  }
  if (expectedLockPubkey != null) {
    final signerXOnly = bip340.getPublicKey(normalizedPriv).toLowerCase();
    final expectedXOnly = normalizeXOnlyPubkey(expectedLockPubkey);
    if (signerXOnly != expectedXOnly) {
      throw const CashuP2pkException(
        'NUT-20 private key does not match quote lock pubkey',
      );
    }
  }
  final aux = auxRandHex == null
      ? randomHex(32)
      : auxRandHex.trim().toLowerCase();
  if (aux.length != 64 || !isValidHex(aux)) {
    throw const CashuP2pkException('auxRandHex must be 32-byte hex');
  }

  final digest = computeNut20MintQuoteDigest(
    quoteId: quoteId,
    outputs: outputs,
  );
  return bip340.sign(normalizedPriv, digest, aux).toLowerCase();
}

/// Verifies a 128-char BIP-340 NUT-20 mint-quote [signatureHex] against
/// [pubkeyHex] (64-char x-only or 66-char `02`/`03` compressed hex).
bool verifyNut20MintQuoteSignature({
  required String quoteId,
  required List<BlindedMessage> outputs,
  required String signatureHex,
  required String pubkeyHex,
}) {
  final sig = signatureHex.trim().toLowerCase();
  if (sig.length != 128 || !isValidHex(sig)) return false;
  try {
    final xOnly = normalizeXOnlyPubkey(pubkeyHex);
    final digest = computeNut20MintQuoteDigest(
      quoteId: quoteId,
      outputs: outputs,
    );
    return bip340.verify(xOnly, digest, sig);
  } on Object {
    return false;
  }
}
