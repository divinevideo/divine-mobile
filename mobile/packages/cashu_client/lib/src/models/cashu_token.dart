// ABOUTME: Cashu token and metadata models for cashuB (v4) and cashuA (v3).
// ABOUTME: Separates lightweight metadata inspection from full proof decoding.

import 'package:cashu_client/src/models/cashu_proof.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// Lightweight metadata extracted from a `cashuB` or `cashuA` token before
/// fetching mint keysets.
@immutable
class CashuTokenMetadata extends Equatable {
  /// Creates [CashuTokenMetadata].
  const CashuTokenMetadata({
    required this.mint,
    required this.unit,
    this.memo,
    this.keysetIds = const <String>[],
    this.totalAmount = 0,
  });

  /// Mint URL as encoded in the token.
  final String mint;

  /// Currency unit (e.g. `"sat"`).
  final String unit;

  /// Optional human-readable memo.
  final String? memo;

  /// Raw keyset IDs (or 16-char short IDs for `cashuB` v2 keysets) present in
  /// the token.
  final List<String> keysetIds;

  /// Sum of proof amounts encoded in the token, computed locally without
  /// contacting the mint.
  final int totalAmount;

  @override
  List<Object?> get props => [mint, unit, memo, keysetIds, totalAmount];
}

/// Decoded Cashu ecash token (`cashuB` v4 or `cashuA` v3).
@immutable
class CashuToken extends Equatable {
  /// Creates a [CashuToken].
  const CashuToken({
    required this.mint,
    required this.unit,
    required this.proofs,
    this.memo,
  });

  /// Mint URL for the token.
  final String mint;

  /// Currency unit (e.g. `"sat"`).
  final String unit;

  /// Optional memo attached to the token.
  final String? memo;

  /// Decoded ecash proofs with full keyset IDs (`16` or `66` hex chars).
  final List<CashuProof> proofs;

  /// Sum of proof amounts in [unit].
  int get totalAmount => proofs.fold(0, (sum, proof) => sum + proof.amount);

  @override
  List<Object?> get props => [mint, unit, memo, proofs];
}
