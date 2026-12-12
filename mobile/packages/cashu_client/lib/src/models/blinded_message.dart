// ABOUTME: NUT-00 blinded message and client-side blinding state models.
// ABOUTME: Retains secret and blinding factor r for unblinding and NUT-12 DLEQ.

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// A blinded output message sent to a Cashu mint for mint, swap, or melt.
@immutable
class BlindedMessage extends Equatable {
  /// Creates a [BlindedMessage].
  const BlindedMessage({
    required this.amount,
    required this.id,
    required this.b_,
  });

  /// Parses a [BlindedMessage] from JSON.
  factory BlindedMessage.fromJson(Map<String, dynamic> json) {
    final amount = json['amount'];
    final id = json['id'];
    final b_ = json['B_'];
    if (amount is! int || amount < 0 || id is! String || b_ is! String) {
      throw const FormatException(
        'BlindedMessage requires non-negative int amount, string id, string B_',
      );
    }
    return BlindedMessage(amount: amount, id: id, b_: b_);
  }

  /// Requested denomination, or zero for a blank melt change output.
  final int amount;

  /// Full keyset ID (`00` or `01` version byte).
  final String id;

  /// Compressed secp256k1 blinded point `B_ = Y + r*G` (66 lowercase hex).
  final String b_;

  /// Serializes to mint wire JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'amount': amount,
    'id': id,
    'B_': b_,
  };

  @override
  List<Object?> get props => [amount, id, b_];
}

/// Client-side blinding record retaining [secret] and [blindingFactorHex] (`r`)
/// alongside the wire [message].
@immutable
class BlindedOutput extends Equatable {
  /// Creates a [BlindedOutput].
  const BlindedOutput({
    required this.secret,
    required this.blindingFactorHex,
    required this.message,
  });

  /// Opaque secret string for this output (random hex or P2PK JSON secret).
  final String secret;

  /// 32-byte lowercase hex blinding scalar `r` (kept for unblinding & DLEQ).
  final String blindingFactorHex;

  /// Wire [BlindedMessage] sent to the mint.
  final BlindedMessage message;

  @override
  List<Object?> get props => [secret, blindingFactorHex, message];
}
