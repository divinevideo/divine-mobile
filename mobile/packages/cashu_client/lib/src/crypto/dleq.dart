// ABOUTME: NUT-12 discrete log equality (DLEQ) offline verification.
// ABOUTME: Verifies DLEQ proofs on unblinded proofs and blind signatures.

import 'dart:convert';
import 'dart:typed_data';

import 'package:cashu_client/src/crypto/bdhke.dart';
import 'package:cashu_client/src/crypto/hex_utils.dart';
import 'package:cashu_client/src/crypto/secp256k1_utils.dart';
import 'package:cashu_client/src/models/blind_signature.dart';
import 'package:cashu_client/src/models/cashu_proof.dart';
import 'package:pointycastle/ecc/api.dart';

/// Verifies the NUT-12 DLEQ proof on an unblinded [proof] against
/// [mintPublicKeyHex] (`A`).
///
/// When [require] is `true` (default, matching NIP-61 and `cashu-ts`
/// `{ require: true }`), a missing `dleq` or missing blinding factor `r`
/// returns `false`.
bool verifyDleqOnProof({
  required CashuProof proof,
  required String mintPublicKeyHex,
  bool require = true,
}) {
  final dleq = proof.dleq;
  if (dleq == null) return !require;
  final rHex = dleq.r;
  if (rHex == null) return false;

  try {
    final r = parseSecp256k1Scalar(rHex);
    final e = parseSecp256k1Scalar(dleq.e);
    final s = parseSecp256k1Scalar(dleq.s);

    final a = decodeSecp256k1PointHex(mintPublicKeyHex);
    final c = decodeSecp256k1PointHex(proof.c);
    final y = hashToCurve(Uint8List.fromList(utf8.encode(proof.secret)));

    final bPrime = (y + (secp256k1G * r))!;
    final cPrime = (c + (a * r))!;

    return _verifyDleqEquation(
      e: e,
      s: s,
      eHex: dleq.e,
      a: a,
      bPrime: bPrime,
      cPrime: cPrime,
    );
  } on Object {
    return false;
  }
}

/// Verifies the NUT-12 DLEQ proof on a mint's raw [signature] (`C_`) given the
/// client's [blindedPointHex] (`B_`) and [mintPublicKeyHex] (`A`).
bool verifyDleqOnBlindSignature({
  required BlindSignature signature,
  required String blindedPointHex,
  required String mintPublicKeyHex,
  bool require = true,
}) {
  final dleq = signature.dleq;
  if (dleq == null) return !require;

  try {
    final e = parseSecp256k1Scalar(dleq.e);
    final s = parseSecp256k1Scalar(dleq.s);

    final a = decodeSecp256k1PointHex(mintPublicKeyHex);
    final bPrime = decodeSecp256k1PointHex(blindedPointHex);
    final cPrime = decodeSecp256k1PointHex(signature.c_);

    return _verifyDleqEquation(
      e: e,
      s: s,
      eHex: dleq.e,
      a: a,
      bPrime: bPrime,
      cPrime: cPrime,
    );
  } on Object {
    return false;
  }
}

bool _verifyDleqEquation({
  required BigInt e,
  required BigInt s,
  required String eHex,
  required ECPoint a,
  required ECPoint bPrime,
  required ECPoint cPrime,
}) {
  final r1 = ((secp256k1G * s)! - (a * e)!)!;
  final r2 = ((bPrime * s)! - (cPrime * e)!)!;
  if (r1.isInfinity || r2.isInfinity) return false;

  final preimage =
      '${encodePointUncompressedHex(r1)}'
      '${encodePointUncompressedHex(r2)}'
      '${encodePointUncompressedHex(a)}'
      '${encodePointUncompressedHex(cPrime)}';
  final expectedE = sha256Hex(utf8.encode(preimage));
  return expectedE == eHex.toLowerCase();
}
