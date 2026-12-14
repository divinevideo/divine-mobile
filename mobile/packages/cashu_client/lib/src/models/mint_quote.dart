// ABOUTME: NUT-04 mint quote, NUT-05 melt quote, and NUT-07 state models.
// ABOUTME: Models quote lifecycles and proof states from the Cashu mint API.

import 'dart:convert';

import 'package:cashu_client/src/models/blind_signature.dart';
import 'package:cashu_client/src/models/blinded_message.dart';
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
    this.pubkey,
    this.amountPaid,
    this.amountIssued,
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
    final rawState = json['state'];
    final rawPaid = json['paid'];
    final rawAmount = json['amount'];
    final rawUnit = json['unit'];
    final rawExpiry = json['expiry'];
    final rawPubkey = json['pubkey'];
    final rawAmountPaid = json['amount_paid'];
    final rawAmountIssued = json['amount_issued'];
    if (rawState != null && rawState is! String) {
      throw const FormatException('MintQuote state must be a string');
    }
    if (rawPaid != null && rawPaid is! bool) {
      throw const FormatException('MintQuote paid must be a bool');
    }
    if (rawAmount != null && (rawAmount is! int || rawAmount <= 0)) {
      throw const FormatException('MintQuote amount must be a positive int');
    }
    if (rawUnit != null && rawUnit is! String) {
      throw const FormatException('MintQuote unit must be a string');
    }
    if (rawExpiry != null && rawExpiry is! int) {
      throw const FormatException('MintQuote expiry must be an int');
    }
    if (rawPubkey != null && rawPubkey is! String) {
      throw const FormatException('MintQuote pubkey must be a string');
    }
    if (rawAmountPaid != null && (rawAmountPaid is! int || rawAmountPaid < 0)) {
      throw const FormatException('MintQuote amount_paid must be nonnegative');
    }
    if (rawAmountIssued != null &&
        (rawAmountIssued is! int || rawAmountIssued < 0)) {
      throw const FormatException(
        'MintQuote amount_issued must be nonnegative',
      );
    }
    final amountPaid = rawAmountPaid as int?;
    final amountIssued = rawAmountIssued as int?;
    final amount = rawAmount as int?;
    final MintQuoteState state;
    if (amountPaid != null && amountIssued != null) {
      if (amountIssued > amountPaid) {
        throw const FormatException('MintQuote issued more than was paid');
      }
      state = amountPaid == 0 || (amount != null && amountPaid < amount)
          ? MintQuoteState.unpaid
          : amountIssued == amountPaid
          ? MintQuoteState.issued
          : MintQuoteState.paid;
    } else {
      state = rawState != null
          ? MintQuoteState.parse(rawState as String)
          : (rawPaid as bool? ?? false)
          ? MintQuoteState.paid
          : MintQuoteState.unpaid;
    }
    return MintQuote(
      quote: quote,
      request: request,
      state: state,
      amount: amount,
      unit: rawUnit as String?,
      expiry: rawExpiry as int?,
      pubkey: (rawPubkey as String?)?.trim().toLowerCase(),
      amountPaid: amountPaid,
      amountIssued: amountIssued,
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

  /// Optional NUT-20 lock pubkey (`02`/`03` compressed hex).
  final String? pubkey;

  /// Amount received by the mint for a NUT-23 quote.
  final int? amountPaid;

  /// Amount already issued on a NUT-23 quote.
  final int? amountIssued;

  /// Amount remaining to issue, or the quoted amount on legacy mints.
  int? get claimableAmount {
    final paid = amountPaid;
    final issued = amountIssued;
    return paid != null && issued != null ? paid - issued : amount;
  }

  @override
  List<Object?> get props => [
    quote,
    request,
    state,
    amount,
    unit,
    expiry,
    pubkey,
    amountPaid,
    amountIssued,
  ];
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
    if (quote is! String ||
        amount is! int ||
        amount <= 0 ||
        feeReserve is! int ||
        feeReserve < 0) {
      throw const FormatException(
        'MeltQuote requires string quote, positive int amount, and '
        'non-negative int fee_reserve',
      );
    }
    final rawState = json['state'];
    final rawPaid = json['paid'];
    final rawUnit = json['unit'];
    final rawExpiry = json['expiry'];
    final rawPreimage = json['payment_preimage'];
    if (rawState != null && rawState is! String) {
      throw const FormatException('MeltQuote state must be a string');
    }
    if (rawPaid != null && rawPaid is! bool) {
      throw const FormatException('MeltQuote paid must be a bool');
    }
    if (rawUnit != null && rawUnit is! String) {
      throw const FormatException('MeltQuote unit must be a string');
    }
    if (rawExpiry != null && rawExpiry is! int) {
      throw const FormatException('MeltQuote expiry must be an int');
    }
    if (rawPreimage != null && rawPreimage is! String) {
      throw const FormatException(
        'MeltQuote payment_preimage must be a string',
      );
    }
    final state = rawState != null
        ? MeltQuoteState.parse(rawState as String)
        : (rawPaid as bool? ?? false)
        ? MeltQuoteState.paid
        : MeltQuoteState.unpaid;

    final rawChange = json['change'];
    final change = <BlindSignature>[];
    if (rawChange != null) {
      if (rawChange is! List) {
        throw const FormatException('MeltQuote change must be an array');
      }
      for (final item in rawChange) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException(
            'MeltQuote change entries must be objects',
          );
        }
        change.add(BlindSignature.fromJson(item));
      }
    }

    return MeltQuote(
      quote: quote,
      amount: amount,
      feeReserve: feeReserve,
      state: state,
      unit: rawUnit as String?,
      expiry: rawExpiry as int?,
      paymentPreimage: rawPreimage as String?,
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
  const ProofStateCheck({required this.y, required this.state, this.witness});

  /// Parses a [ProofStateCheck] from mint JSON.
  factory ProofStateCheck.fromJson(Map<String, dynamic> json) {
    final y = json['Y'];
    final state = json['state'];
    if (y is! String || state is! String) {
      throw const FormatException(
        'ProofStateCheck requires string Y and string state',
      );
    }
    final rawWitness = json['witness'];
    final String? witness;
    if (rawWitness == null) {
      witness = null;
    } else if (rawWitness is String) {
      witness = rawWitness;
    } else if (rawWitness is Map<String, dynamic>) {
      witness = jsonEncode(rawWitness);
    } else {
      throw const FormatException(
        'ProofStateCheck witness must be a string or JSON object',
      );
    }
    return ProofStateCheck(
      y: y.toLowerCase(),
      state: ProofSpendState.parse(state),
      witness: witness,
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

/// Paired outputs and blind signatures returned by `POST /v1/restore`
/// (NUT-09).
@immutable
class RestoreResult extends Equatable {
  /// Creates a [RestoreResult].
  const RestoreResult({required this.outputs, required this.signatures});

  /// Blinded messages that the mint previously signed.
  final List<BlindedMessage> outputs;

  /// Corresponding blind signatures (same length and order as [outputs]).
  final List<BlindSignature> signatures;

  /// Whether the mint returned zero signatures for the queried outputs.
  bool get isEmpty => signatures.isEmpty;

  @override
  List<Object?> get props => [outputs, signatures];
}
