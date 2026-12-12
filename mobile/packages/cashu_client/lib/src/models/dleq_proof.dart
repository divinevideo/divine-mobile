// ABOUTME: NUT-12 discrete log equality (DLEQ) proof model.
// ABOUTME: Carries (e, s) from the mint and optional blinding factor r.

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// NUT-12 discrete log equality (DLEQ) proof attached to a blind signature or
/// unblinded Cashu proof.
@immutable
class DleqProof extends Equatable {
  /// Creates a [DleqProof].
  const DleqProof({
    required this.e,
    required this.s,
    this.r,
  });

  /// Parses a [DleqProof] from a JSON map.
  factory DleqProof.fromJson(Map<String, dynamic> json) {
    final e = json['e'];
    final s = json['s'];
    final r = json['r'];
    if (e is! String || s is! String) {
      throw const FormatException('DLEQ proof requires string fields e and s');
    }
    final String? rHex;
    if (r == null) {
      rHex = null;
    } else if (r is String) {
      rHex = r.toLowerCase();
    } else {
      throw const FormatException('DLEQ field r must be a hex string');
    }
    return DleqProof(
      e: e.toLowerCase(),
      s: s.toLowerCase(),
      r: rHex,
    );
  }

  /// 32-byte lowercase hex challenge scalar `e`.
  final String e;

  /// 32-byte lowercase hex response scalar `s`.
  final String s;

  /// 32-byte lowercase hex blinding factor `r` (present on unblinded proofs
  /// so third parties can verify NUT-12 offline).
  final String? r;

  /// Returns a copy with [r] attached.
  DleqProof withBlindingFactor(String blindingFactorHex) => DleqProof(
    e: e,
    s: s,
    r: blindingFactorHex.toLowerCase(),
  );

  /// Serializes this DLEQ proof to JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'e': e,
    's': s,
    if (r != null) 'r': r,
  };

  @override
  List<Object?> get props => [e, s, r];
}
