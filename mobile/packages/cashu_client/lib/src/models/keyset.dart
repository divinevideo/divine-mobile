// ABOUTME: NUT-01/NUT-02 mint keyset metadata and public key set models.
// ABOUTME: Carries keyset ID, unit, active status, input_fee_ppk, and keys.

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// Metadata for a single mint keyset returned by `GET /v1/keysets`.
@immutable
class CashuKeysetInfo extends Equatable {
  /// Creates a [CashuKeysetInfo].
  const CashuKeysetInfo({
    required this.id,
    required this.unit,
    required this.active,
    this.inputFeePpk = 0,
    this.finalExpiry,
  });

  /// Parses a [CashuKeysetInfo] from JSON.
  factory CashuKeysetInfo.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final unit = json['unit'];
    final active = json['active'];
    final inputFeePpk = json['input_fee_ppk'];
    final finalExpiry = json['final_expiry'];
    if (id is! String || unit is! String || active is! bool) {
      throw const FormatException(
        'Keyset info requires string id, string unit, and bool active',
      );
    }
    if (inputFeePpk != null && (inputFeePpk is! int || inputFeePpk < 0)) {
      throw const FormatException(
        'Keyset info input_fee_ppk must be a non-negative int',
      );
    }
    if (finalExpiry != null && finalExpiry is! int) {
      throw const FormatException('Keyset info final_expiry must be an int');
    }
    return CashuKeysetInfo(
      id: id.toLowerCase(),
      unit: unit.toLowerCase(),
      active: active,
      inputFeePpk: inputFeePpk as int? ?? 0,
      finalExpiry: finalExpiry as int?,
    );
  }

  /// Full keyset ID (`16` hex for `00` v1, `66` hex for `01` v2).
  final String id;

  /// Currency unit (e.g. `"sat"`).
  final String unit;

  /// Whether the mint accepts new blind outputs on this keyset.
  final bool active;

  /// Input fee rate in parts-per-thousand (`input_fee_ppk`, NUT-02).
  final int inputFeePpk;

  /// Optional NUT-02 v2 final expiry unix timestamp.
  final int? finalExpiry;

  /// Computes the NUT-02 input fee for [proofCount] proofs on this keyset:
  /// `ceil(proofCount * inputFeePpk / 1000)`.
  int feeForProofCount(int proofCount) {
    if (inputFeePpk <= 0 || proofCount <= 0) return 0;
    final totalPpk =
        BigInt.from(proofCount) * BigInt.from(inputFeePpk) + BigInt.from(999);
    return (totalPpk ~/ BigInt.from(1000)).toInt();
  }

  @override
  List<Object?> get props => [id, unit, active, inputFeePpk, finalExpiry];
}

/// Public keys for a single mint keyset returned by `GET /v1/keys` or
/// `GET /v1/keys/{keyset_id}`.
@immutable
class CashuKeysetKeys extends Equatable {
  /// Creates a [CashuKeysetKeys].
  const CashuKeysetKeys({
    required this.id,
    required this.unit,
    required this.keys,
    this.largeDenominationKeys = const <BigInt, String>{},
  });

  /// Parses a [CashuKeysetKeys] from JSON.
  factory CashuKeysetKeys.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final unit = json['unit'];
    final rawKeys = json['keys'];
    if (id is! String || unit is! String || rawKeys is! Map<String, dynamic>) {
      throw const FormatException(
        'Keyset keys requires string id, string unit, and map keys',
      );
    }
    final parsedKeys = <int, String>{};
    final largeKeys = <BigInt, String>{};
    for (final entry in rawKeys.entries) {
      final pubkey = entry.value;
      if (!_denominationPattern.hasMatch(entry.key) || pubkey is! String) {
        throw const FormatException('Invalid mint keyset denomination or key');
      }
      final amount = BigInt.parse(entry.key);
      if (amount > _maxWireDenomination) {
        throw const FormatException('Mint keyset denomination exceeds uint64');
      }
      if (amount > _maxWalletDenomination) {
        largeKeys[amount] = pubkey.toLowerCase();
      } else {
        parsedKeys[amount.toInt()] = pubkey.toLowerCase();
      }
    }
    return CashuKeysetKeys(
      id: id.toLowerCase(),
      unit: unit.toLowerCase(),
      keys: Map<int, String>.unmodifiable(parsedKeys),
      largeDenominationKeys: Map<BigInt, String>.unmodifiable(largeKeys),
    );
  }

  static final _denominationPattern = RegExp(r'^[1-9][0-9]{0,19}$');
  static final BigInt _maxWireDenomination = (BigInt.one << 64) - BigInt.one;
  static final _maxWalletDenomination = BigInt.from(0x1fffffffffffff);

  /// Full keyset ID.
  final String id;

  /// Currency unit (e.g. `"sat"`).
  final String unit;

  /// Keys for denominations that fit the token codec's exact integer range.
  final Map<int, String> keys;

  /// Larger wire denominations retained for keyset verification, not spending.
  final Map<BigInt, String> largeDenominationKeys;

  /// All wire denominations with their compressed public keys.
  Map<BigInt, String> get keysForIdDerivation => {
    for (final entry in keys.entries) BigInt.from(entry.key): entry.value,
    ...largeDenominationKeys,
  };

  /// Returns the compressed mint public key for [amount], or `null` if absent.
  String? publicKeyForAmount(int amount) => keys[amount];

  @override
  List<Object?> get props => [id, unit, keys, largeDenominationKeys];
}
