// ABOUTME: NUT-04 mint quote, NUT-05 melt quote, and NUT-07 state models.
// ABOUTME: Models quote lifecycles and proof states from the Cashu mint API.

import 'package:cashu_client/src/models/blind_signature.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// NUT-04 mint quote state.
enum MintQuoteState {
  /// Invoice has not been paid yet.
  unpaid,

  /// Invoice is paid and ready to mint.
  paid,

  /// Tokens have already been issued for this quote.
  issued,

  /// Unrecognized state returned by a mint.
  unknown;

  /// Parses a NUT-04 state string (case-insensitive).
  static MintQuoteState parse(String? value) => switch (value?.toUpperCase()) {
    'UNPAID' => MintQuoteState.unpaid,
    'PAID' => MintQuoteState.paid,
    'ISSUED' => MintQuoteState.issued,
    _ => MintQuoteState.unknown,
  };
}

/// NUT-04 Lightning mint quote (`POST /v1/mint/quote/bolt11`).
@immutable
class MintQuote extends Equatable {
  /// Creates a [MintQuote].
  const MintQuote({
    required this.quote,
    required this.request,
    required this.state,
    this.amount,
    this.unit,
    this.expiry,
  });

  /// Parses a [MintQuote] from mint JSON.
  factory MintQuote.fromJson(Map<String, dynamic> json) {
    final quote = json['quote'];
    final request = json['request'];
    if (quote is! String || request is! String) {
      throw const FormatException(
        'MintQuote requires string quote and string request',
      );
    }
    final rawState = json['state'] as String?;
    final legacyPaid = json['paid'] as bool?;
    final state = rawState != null
        ? MintQuoteState.parse(rawState)
        : (legacyPaid ?? false)
        ? MintQuoteState.paid
        : MintQuoteState.unpaid;
    return MintQuote(
      quote: quote,
      request: request,
      state: state,
      amount: json['amount'] as int?,
      unit: json['unit'] as String?,
      expiry: json['expiry'] as int?,
    );
  }

  /// Mint-assigned quote ID.
  final String quote;

  /// BOLT11 Lightning invoice to pay.
  final String request;

  /// Current quote state.
  final MintQuoteState state;

  /// Optional echoed amount.
  final int? amount;

  /// Optional echoed unit.
  final String? unit;

  /// Optional unix expiry timestamp.
  final int? expiry;

  @override
  List<Object?> get props => [quote, request, state, amount, unit, expiry];
}

/// NUT-05 melt quote state.
enum MeltQuoteState {
  /// Invoice has not been paid yet.
  unpaid,

  /// Lightning payment is currently in flight.
  pending,

  /// Lightning invoice has been paid.
  paid,

  /// Unrecognized state returned by a mint.
  unknown;

  /// Parses a NUT-05 state string (case-insensitive).
  static MeltQuoteState parse(String? value) => switch (value?.toUpperCase()) {
    'UNPAID' => MeltQuoteState.unpaid,
    'PENDING' => MeltQuoteState.pending,
    'PAID' => MeltQuoteState.paid,
    _ => MeltQuoteState.unknown,
  };
}

/// NUT-05 Lightning melt quote (`POST /v1/melt/quote/bolt11` and melt response).
@immutable
class MeltQuote extends Equatable {
  /// Creates a [MeltQuote].
  const MeltQuote({
    required this.quote,
    required this.amount,
    required this.feeReserve,
    required this.state,
    this.unit,
    this.expiry,
    this.paymentPreimage,
    this.change = const <BlindSignature>[],
  });

  /// Parses a [MeltQuote] from mint JSON.
  factory MeltQuote.fromJson(Map<String, dynamic> json) {
    final quote = json['quote'];
    final amount = json['amount'];
    final feeReserve = json['fee_reserve'];
    if (quote is! String || amount is! int || feeReserve is! int) {
      throw const FormatException(
        'MeltQuote requires string quote, int amount, and int fee_reserve',
      );
    }
    final rawState = json['state'] as String?;
    final legacyPaid = json['paid'] as bool?;
    final state = rawState != null
        ? MeltQuoteState.parse(rawState)
        : (legacyPaid ?? false)
        ? MeltQuoteState.paid
        : MeltQuoteState.unpaid;

    final rawChange = json['change'];
    final change = <BlindSignature>[];
    if (rawChange is List) {
      for (final item in rawChange) {
        if (item is Map<String, dynamic>) {
          change.add(BlindSignature.fromJson(item));
        }
      }
    }

    return MeltQuote(
      quote: quote,
      amount: amount,
      feeReserve: feeReserve,
      state: state,
      unit: json['unit'] as String?,
      expiry: json['expiry'] as int?,
      paymentPreimage: json['payment_preimage'] as String?,
      change: List<BlindSignature>.unmodifiable(change),
    );
  }

  /// Mint-assigned quote ID.
  final String quote;

  /// Invoice amount in [unit].
  final int amount;

  /// Lightning routing fee reserve required by the mint.
  final int feeReserve;

  /// Current melt quote state.
  final MeltQuoteState state;

  /// Optional unit.
  final String? unit;

  /// Optional unix expiry timestamp.
  final int? expiry;

  /// Lightning payment preimage when [state] is [MeltQuoteState.paid].
  final String? paymentPreimage;

  /// Optional NUT-08 blind change signatures returned after melting.
  final List<BlindSignature> change;

  @override
  List<Object?> get props => [
    quote,
    amount,
    feeReserve,
    state,
    unit,
    expiry,
    paymentPreimage,
    change,
  ];
}

/// NUT-07 proof spendability state.
enum ProofSpendState {
  /// Proof has not been spent and is not locked in a pending operation.
  unspent,

  /// Proof is currently locked in an in-flight melt/swap.
  pending,

  /// Proof has already been spent at the mint.
  spent,

  /// Unrecognized state returned by a mint.
  unknown;

  /// Parses a NUT-07 proof state string (case-insensitive).
  static ProofSpendState parse(String? value) => switch (value?.toUpperCase()) {
    'UNSPENT' => ProofSpendState.unspent,
    'PENDING' => ProofSpendState.pending,
    'SPENT' => ProofSpendState.spent,
    _ => ProofSpendState.unknown,
  };
}

/// A single entry returned by `POST /v1/checkstate` (NUT-07).
@immutable
class ProofStateCheck extends Equatable {
  /// Creates a [ProofStateCheck].
  const ProofStateCheck({
    required this.y,
    required this.state,
    this.witness,
  });

  /// Parses a [ProofStateCheck] from mint JSON.
  factory ProofStateCheck.fromJson(Map<String, dynamic> json) {
    final y = json['Y'];
    final state = json['state'];
    if (y is! String || state is! String) {
      throw const FormatException(
        'ProofStateCheck requires string Y and string state',
      );
    }
    return ProofStateCheck(
      y: y.toLowerCase(),
      state: ProofSpendState.parse(state),
      witness: json['witness'] as String?,
    );
  }

  /// Compressed secp256k1 point `Y = hash_to_curve(secret)` (66 hex chars).
  final String y;

  /// Spendability state at the mint.
  final ProofSpendState state;

  /// Optional witness string recorded by the mint when spent.
  final String? witness;

  @override
  List<Object?> get props => [y, state, witness];
}
