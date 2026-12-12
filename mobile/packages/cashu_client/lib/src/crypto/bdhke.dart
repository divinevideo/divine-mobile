// ABOUTME: NUT-00 blind Diffie-Hellman key exchange (BDHKE) operations.
// ABOUTME: Implements hash_to_curve, blinding, and unblinding.

import 'dart:convert';
import 'dart:typed_data';

import 'package:cashu_client/src/crypto/dleq.dart';
import 'package:cashu_client/src/crypto/hex_utils.dart';
import 'package:cashu_client/src/crypto/keyset_id.dart';
import 'package:cashu_client/src/crypto/secp256k1_utils.dart';
import 'package:cashu_client/src/exceptions/cashu_exception.dart';
import 'package:cashu_client/src/models/blind_signature.dart';
import 'package:cashu_client/src/models/blinded_message.dart';
import 'package:cashu_client/src/models/cashu_proof.dart';
import 'package:pointycastle/ecc/api.dart';

final Uint8List _hashToCurveDomainSeparator = Uint8List.fromList(
  utf8.encode('Secp256k1_HashToCurve_Cashu_'),
);

/// Maps arbitrary [message] bytes to a secp256k1 curve point `Y` per NUT-00
/// (`Secp256k1_HashToCurve_Cashu_` domain separator + uint32le counter).
ECPoint hashToCurve(Uint8List message) {
  final msgHashInput = BytesBuilder(copy: false)
    ..add(_hashToCurveDomainSeparator)
    ..add(message);
  final msgHash = sha256Bytes(msgHashInput.takeBytes());

  final candidateInput = Uint8List(36)..setRange(0, 32, msgHash);
  final counterView = ByteData.sublistView(candidateInput, 32, 36);
  final compressed = Uint8List(33)..[0] = 0x02;

  for (var counter = 0; counter < 0x10000; counter++) {
    counterView.setUint32(0, counter, Endian.little);
    final xBytes = sha256Bytes(candidateInput);
    compressed.setRange(1, 33, xBytes);
    final point = tryDecodeSecp256k1Point(compressed);
    if (point != null) {
      return point;
    }
  }
  throw const CashuException('hash_to_curve failed to find a valid point');
}

/// Computes the compressed 33-byte hex point `Y = hash_to_curve(utf8(secret))`
/// used for NUT-07 `/v1/checkstate` queries and NUT-12 DLEQ verification.
String computeProofYHex(String secret) => encodePointCompressedHex(
  hashToCurve(Uint8List.fromList(utf8.encode(secret))),
);

/// Blinds [secret] for denomination [amount] on [keysetId], retaining the
/// blinding scalar `r` inside the returned [BlindedOutput].
///
/// Use amount zero for a NUT-08 blank melt change output.
/// Validates [keysetId] is a supported `00`/`01` keyset (Decision D12).
BlindedOutput blindMessage({
  required String secret,
  required int amount,
  required String keysetId,
  String? blindingFactorHex,
}) {
  final validatedKeysetId = assertSupportedKeysetId(keysetId);
  if (amount < 0) {
    throw ArgumentError.value(amount, 'amount', 'Must be non-negative');
  }
  final r = blindingFactorHex != null
      ? parseSecp256k1Scalar(blindingFactorHex)
      : generateRandomScalar();
  final rHex = bytesToHex(bigIntToBytes32(r));

  final y = hashToCurve(Uint8List.fromList(utf8.encode(secret)));
  final b_ = (y + (secp256k1G * r))!;

  return BlindedOutput(
    secret: secret,
    blindingFactorHex: rHex,
    message: BlindedMessage(
      amount: amount,
      id: validatedKeysetId,
      b_: encodePointCompressedHex(b_),
    ),
  );
}

/// Unblinds a mint's [signature] (`C_`) using the client's [output] (`r`,
/// `secret`) and the mint's public key [mintPublicKeyHex] (`A`) for that
/// denomination: `C = C_ - r * A`.
///
/// For a NUT-08 blank output (amount zero), the mint sets the amount in
/// the returned signature. Match change signatures to the leading blank
/// outputs in the order they were sent.
///
/// When the mint returned a NUT-12 DLEQ proof, attaches `r` to it and verifies
/// it offline. When [requireDleq] is `true`, throws [CashuDleqException] if
/// the mint omitted DLEQ or if verification fails.
CashuProof unblindSignature({
  required BlindSignature signature,
  required BlindedOutput output,
  required String mintPublicKeyHex,
  bool requireDleq = false,
}) {
  final validatedKeysetId = assertSupportedKeysetId(signature.id);
  final requestedAmount = output.message.amount;
  if (validatedKeysetId != output.message.id ||
      signature.amount <= 0 ||
      (requestedAmount != 0 && signature.amount != requestedAmount)) {
    throw const CashuException(
      'BlindSignature keyset ID or amount does not match BlindedOutput',
    );
  }

  final r = parseSecp256k1Scalar(output.blindingFactorHex);
  final c_ = decodeSecp256k1PointHex(signature.c_);
  final a = decodeSecp256k1PointHex(mintPublicKeyHex);

  final rA = (a * r)!;
  final c = (c_ - rA)!;

  final dleqWithR = signature.dleq?.withBlindingFactor(
    output.blindingFactorHex,
  );
  final proof = CashuProof(
    id: validatedKeysetId,
    amount: signature.amount,
    secret: output.secret,
    c: encodePointCompressedHex(c),
    dleq: dleqWithR,
  );

  if (requireDleq || dleqWithR != null) {
    final valid = verifyDleqOnProof(
      proof: proof,
      mintPublicKeyHex: mintPublicKeyHex,
    );
    if (!valid) {
      throw const CashuDleqException(
        'NUT-12 DLEQ verification failed on unblinded proof',
      );
    }
  }

  return proof;
}
