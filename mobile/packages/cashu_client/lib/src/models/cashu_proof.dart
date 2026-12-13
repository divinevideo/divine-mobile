// ABOUTME: Cashu ecash proof model with event and mint wire serializers.
// ABOUTME: Preserves opaque secrets, unknown fields, DLEQ, and witness forms.

import 'dart:convert';

import 'package:cashu_client/src/codecs/cashu_json.dart';
import 'package:cashu_client/src/models/dleq_proof.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// A single unblinded Cashu ecash proof.
@immutable
class CashuProof extends Equatable {
  /// Creates a [CashuProof].
  const CashuProof({
    required this.id,
    required this.amount,
    required this.secret,
    required this.c,
    this.dleq,
    this.witness,
    this.extraFields = const <String, dynamic>{},
  });

  /// Parses a [CashuProof] from a JSON map.
  ///
  /// Accepts `witness` as either a JSON-encoded string (NUT-11 mint wire
  /// format) or a JSON map (as emitted by `@cashu/cashu-ts` `serializeProofs`).
  /// Preserves unrecognized top-level fields in [extraFields].
  factory CashuProof.fromJson(Map<String, dynamic> json) {
    validateCashuJsonDepth(json);
    final id = json['id'];
    final amount = json['amount'];
    final secret = json['secret'];
    final c = json['C'];
    if (id is! String ||
        amount is! int ||
        amount <= 0 ||
        secret is! String ||
        c is! String) {
      throw const FormatException(
        'Cashu proof requires string id, positive int amount, '
        'string secret, string C',
      );
    }

    DleqProof? dleq;
    final rawDleq = json['dleq'];
    if (rawDleq != null) {
      if (rawDleq is! Map<String, dynamic>) {
        throw const FormatException('Proof dleq field must be a JSON object');
      }
      dleq = DleqProof.fromJson(rawDleq);
    }

    Map<String, dynamic>? witness;
    final rawWitness = json['witness'];
    if (rawWitness != null) {
      if (rawWitness is String) {
        final decoded = decodeCashuJson(rawWitness);
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException(
            'Proof witness string must decode to a JSON object',
          );
        }
        witness = Map<String, dynamic>.unmodifiable(decoded);
      } else if (rawWitness is Map<String, dynamic>) {
        witness = Map<String, dynamic>.unmodifiable(rawWitness);
      } else {
        throw const FormatException(
          'Proof witness must be a JSON string or object',
        );
      }
    }

    final extra = <String, dynamic>{};
    for (final entry in json.entries) {
      if (!_knownKeys.contains(entry.key)) {
        extra[entry.key] = entry.value;
      }
    }

    return CashuProof(
      id: id,
      amount: amount,
      secret: secret,
      c: c,
      dleq: dleq,
      witness: witness,
      extraFields: Map<String, dynamic>.unmodifiable(extra),
    );
  }

  static const Set<String> _knownKeys = <String>{
    'id',
    'amount',
    'secret',
    'C',
    'dleq',
    'witness',
  };

  /// Full keyset ID (16 hex chars for `00` v1, 66 hex chars for `01` v2).
  final String id;

  /// Proof denomination as a plain integer.
  final int amount;

  /// Opaque proof secret string. Never re-serialize before hashing or signing.
  final String secret;

  /// Compressed secp256k1 point `C` (66 lowercase hex chars).
  final String c;

  /// Optional NUT-12 DLEQ proof (required on NIP-61 kind 9321 nutzaps).
  final DleqProof? dleq;

  /// Optional NUT-11 witness object (e.g. `{"signatures": ["..."]}`).
  final Map<String, dynamic>? witness;

  /// Unrecognized fields preserved verbatim across proof rollovers.
  final Map<String, dynamic> extraFields;

  /// Whether this proof carries a `p2pk_e` blinded-key lock (out of scope v1).
  bool get hasBlindedP2pkKey => extraFields.containsKey('p2pk_e');

  /// Returns a copy with updated fields.
  CashuProof copyWith({
    String? id,
    int? amount,
    String? secret,
    String? c,
    DleqProof? dleq,
    bool clearDleq = false,
    Map<String, dynamic>? witness,
    bool clearWitness = false,
    Map<String, dynamic>? extraFields,
  }) => CashuProof(
    id: id ?? this.id,
    amount: amount ?? this.amount,
    secret: secret ?? this.secret,
    c: c ?? this.c,
    dleq: clearDleq ? null : (dleq ?? this.dleq),
    witness: clearWitness ? null : (witness ?? this.witness),
    extraFields: extraFields ?? this.extraFields,
  );

  /// Serializes this proof for Nostr events (kind `7375` content and kind
  /// `9321` `proof` tags), matching `@cashu/cashu-ts` `serializeProofs()`:
  /// integer `amount`, preserves `dleq` and unknown fields, and writes
  /// `witness` as a JSON object when present.
  Map<String, dynamic> toEventJson() => <String, dynamic>{
    ...extraFields,
    'id': id,
    'amount': amount,
    'secret': secret,
    'C': c,
    if (dleq != null) 'dleq': dleq!.toJson(),
    if (witness != null) 'witness': witness,
  };

  /// Serializes this proof for mint HTTP requests (`/v1/swap`, `/v1/melt`):
  /// strips `dleq` and encodes `witness` as a JSON string per NUT-11.
  Map<String, dynamic> toMintJson() => <String, dynamic>{
    ...extraFields,
    'id': id,
    'amount': amount,
    'secret': secret,
    'C': c,
    if (witness != null) 'witness': jsonEncode(witness),
  };

  @override
  List<Object?> get props => [
    id,
    amount,
    secret,
    c,
    dleq,
    witness,
    extraFields,
  ];
}
