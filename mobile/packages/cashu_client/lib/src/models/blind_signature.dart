// ABOUTME: NUT-00 blind signature model returned by a Cashu mint.
// ABOUTME: Includes optional NUT-12 DLEQ proof returned by /v1/mint and /v1/swap.

import 'package:cashu_client/src/models/dleq_proof.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// A blind signature (`C_ = a * B_`) returned by a Cashu mint.
@immutable
class BlindSignature extends Equatable {
  /// Creates a [BlindSignature].
  const BlindSignature({
    required this.amount,
    required this.id,
    required this.c_,
    this.dleq,
  });

  /// Parses a [BlindSignature] from mint JSON.
  factory BlindSignature.fromJson(Map<String, dynamic> json) {
    final amount = json['amount'];
    final id = json['id'];
    final c_ = json['C_'];
    if (amount is! int || amount <= 0 || id is! String || c_ is! String) {
      throw const FormatException(
        'BlindSignature requires positive int amount, string id, string C_',
      );
    }
    DleqProof? dleq;
    final rawDleq = json['dleq'];
    if (rawDleq != null) {
      if (rawDleq is! Map<String, dynamic>) {
        throw const FormatException('BlindSignature dleq must be a JSON map');
      }
      dleq = DleqProof.fromJson(rawDleq);
    }
    return BlindSignature(
      amount: amount,
      id: id,
      c_: c_,
      dleq: dleq,
    );
  }

  /// Denomination signed by the mint.
  final int amount;

  /// Full keyset ID.
  final String id;

  /// Compressed secp256k1 blind signature point `C_` (66 lowercase hex).
  final String c_;

  /// Optional NUT-12 DLEQ proof returned by the mint (`e` and `s`).
  final DleqProof? dleq;

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'amount': amount,
    'id': id,
    'C_': c_,
    if (dleq != null) 'dleq': dleq!.toJson(),
  };

  @override
  List<Object?> get props => [amount, id, c_, dleq];
}
