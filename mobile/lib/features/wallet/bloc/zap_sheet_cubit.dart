// ABOUTME: Cubit managing the Zap modal bottom sheet flow and inline top-up.
// ABOUTME: Pure state layer; enforces safe handling of unknown payment outcomes.

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:wallet_repository/wallet_repository.dart';

/// Phase of the Zap bottom sheet flow.
enum ZapSheetPhase {
  /// Looking up an earlier payment before offering a new one.
  checking,

  /// Selecting amount and optional note.
  idle,

  /// Creating or waiting on an inline Lightning deposit invoice.
  depositing,

  /// Submitting the zap payment.
  sending,

  /// Zap returned a terminal or uncertain [ZapPaymentResult].
  result,
}

/// Immutable state for [ZapSheetCubit].
class ZapSheetState extends Equatable {
  /// Creates a [ZapSheetState].
  const ZapSheetState({
    required this.target,
    required this.snapshot,
    this.selectedAmountSats = 21,
    this.comment = '',
    this.phase = ZapSheetPhase.idle,
    this.depositQuote,
    this.lastResult,
    this.hasError = false,
    this.depositStillPending = false,
    this.isWalletNotReady = false,
  });

  /// Recipient and optional video target.
  final ZapTarget target;

  /// Latest live wallet snapshot.
  final WalletSnapshot snapshot;

  /// Currently selected zap amount in satoshis, or zero for invalid input.
  final int selectedAmountSats;

  /// Optional comment attached to the zap.
  final String comment;

  /// Current modal phase.
  final ZapSheetPhase phase;

  /// Inline deposit quote when balance is insufficient.
  final DepositQuote? depositQuote;

  /// Result from the most recent [ZapSheetCubit.sendZap] call.
  final ZapPaymentResult? lastResult;

  /// Whether an inline action failed.
  final bool hasError;

  /// Whether the last inline deposit check reported unpaid.
  final bool depositStillPending;

  /// Whether initialization has not completed (e.g., signer approval needed).
  final bool isWalletNotReady;

  /// Whether the current wallet balance covers [selectedAmountSats].
  bool get hasSufficientBalance => snapshot.totalSats >= selectedAmountSats;

  /// Minimum satoshi shortfall needed to fund [selectedAmountSats].
  int get shortfallSats {
    final diff = selectedAmountSats - snapshot.totalSats;
    return diff > 0 ? diff : 0;
  }

  /// Returns a copy with updated fields.
  ZapSheetState copyWith({
    WalletSnapshot? snapshot,
    int? selectedAmountSats,
    String? comment,
    ZapSheetPhase? phase,
    DepositQuote? depositQuote,
    bool clearDepositQuote = false,
    ZapPaymentResult? lastResult,
    bool clearLastResult = false,
    bool? hasError,
    bool? depositStillPending,
    bool? isWalletNotReady,
  }) => ZapSheetState(
    target: target,
    snapshot: snapshot ?? this.snapshot,
    selectedAmountSats: selectedAmountSats ?? this.selectedAmountSats,
    comment: comment ?? this.comment,
    phase: phase ?? this.phase,
    depositQuote: clearDepositQuote
        ? null
        : (depositQuote ?? this.depositQuote),
    lastResult: clearLastResult ? null : (lastResult ?? this.lastResult),
    hasError: hasError ?? this.hasError,
    depositStillPending: depositStillPending ?? this.depositStillPending,
    isWalletNotReady: isWalletNotReady ?? this.isWalletNotReady,
  );

  @override
  bool get stringify => false;

  @override
  List<Object?> get props => <Object?>[
    target,
    snapshot,
    selectedAmountSats,
    comment,
    phase,
    depositQuote,
    lastResult,
    hasError,
    depositStillPending,
    isWalletNotReady,
  ];
}

/// Cubit driving the Zap bottom sheet on videos and profiles.
class ZapSheetCubit extends Cubit<ZapSheetState>
    with CloseGuardedEmit<ZapSheetState> {
  /// Creates a [ZapSheetCubit].
  ZapSheetCubit({
    required WalletRepository walletRepository,
    required ZapTarget target,
  }) : _repository = walletRepository,
       super(
         ZapSheetState(
           target: target,
           snapshot: walletRepository.currentSnapshot,
           selectedAmountSats: kZapPresetAmountsSats.first,
         ),
       ) {
    _snapshotSubscription = _repository.snapshotStream.listen((snapshot) {
      emitIfOpen(state.copyWith(snapshot: snapshot));
    });
  }

  final WalletRepository _repository;
  StreamSubscription<WalletSnapshot>? _snapshotSubscription;

  /// Updates the chosen zap amount in satoshis. Zero clears the selection.
  void selectAmount(int amountSats) {
    if (amountSats < 0) return;
    emit(
      state.copyWith(
        selectedAmountSats: amountSats,
        hasError: false,
        clearLastResult: true,
        phase: state.phase == ZapSheetPhase.result
            ? ZapSheetPhase.idle
            : state.phase,
      ),
    );
  }

  /// Updates the optional zap comment.
  void setComment(String comment) {
    emit(state.copyWith(comment: comment));
  }

  /// Resumes a prior payment when a sheet is opened for the same target.
  Future<void> resumeZap() async {
    if (!_repository.isEnabled) return;
    emit(state.copyWith(phase: ZapSheetPhase.checking));
    try {
      final previous = await _repository.resumeZap(state.target);
      emitIfOpen(
        state.copyWith(
          phase: previous == null ? ZapSheetPhase.idle : ZapSheetPhase.result,
          snapshot: _repository.currentSnapshot,
          lastResult: previous,
        ),
      );
    } on Object {
      emitIfOpen(state.copyWith(phase: ZapSheetPhase.idle, hasError: true));
    }
  }

  /// Allows a subsequent gift once the user has seen the paid result.
  Future<bool> acknowledgePayment() async {
    final confirmationId = state.lastResult?.confirmationId;
    if (confirmationId == null) return true;
    try {
      await _repository.acknowledgeZap(state.target, confirmationId);
      return true;
    } on Object {
      emitIfOpen(state.copyWith(hasError: true));
      return false;
    }
  }

  /// Submits the zap payment.
  Future<void> sendZap() async {
    if (!_repository.isEnabled) return;
    if (state.selectedAmountSats <= 0) return;
    if (state.phase != ZapSheetPhase.idle) return;

    emitIfOpen(
      state.copyWith(
        phase: ZapSheetPhase.sending,
        isWalletNotReady: false,
        hasError: false,
        clearLastResult: true,
      ),
    );

    try {
      final init = await _repository.ensureInitialized(userInitiated: true);
      if (!init.isReady) {
        emitIfOpen(
          state.copyWith(
            phase: ZapSheetPhase.idle,
            snapshot: init.snapshot,
            isWalletNotReady: true,
          ),
        );
        return;
      }

      final result = await _repository.sendZap(
        target: state.target,
        amountSats: state.selectedAmountSats,
        comment: state.comment.trim(),
      );
      emitIfOpen(
        state.copyWith(
          phase: ZapSheetPhase.result,
          snapshot: _repository.currentSnapshot,
          lastResult: result,
        ),
      );
    } on Object {
      emitIfOpen(
        state.copyWith(
          phase: ZapSheetPhase.idle,
          hasError: true,
        ),
      );
    }
  }

  /// Starts an inline Lightning deposit to cover the shortfall for this zap.
  Future<void> startInlineDeposit() async {
    if (!_repository.isEnabled) return;
    final amountToFund = state.shortfallSats > 0
        ? state.shortfallSats
        : state.selectedAmountSats;
    if (amountToFund <= 0) return;

    emitIfOpen(
      state.copyWith(
        phase: ZapSheetPhase.depositing,
        isWalletNotReady: false,
        hasError: false,
        depositStillPending: false,
      ),
    );

    try {
      final init = await _repository.ensureInitialized(userInitiated: true);
      if (!init.isReady) {
        emitIfOpen(
          state.copyWith(
            phase: ZapSheetPhase.idle,
            snapshot: init.snapshot,
            isWalletNotReady: true,
          ),
        );
        return;
      }

      final quote = await _repository.createDepositQuote(
        amountSats: amountToFund,
      );
      emitIfOpen(
        state.copyWith(
          phase: ZapSheetPhase.depositing,
          depositQuote: quote,
          depositStillPending: false,
        ),
      );
    } on Object {
      emitIfOpen(
        state.copyWith(
          phase: ZapSheetPhase.idle,
          clearDepositQuote: true,
          hasError: true,
        ),
      );
    }
  }

  /// Checks and claims the active inline deposit quote.
  Future<void> checkInlineDeposit() async {
    final quote = state.depositQuote;
    if (!_repository.isEnabled || quote == null) return;
    emitIfOpen(
      state.copyWith(hasError: false, depositStillPending: false),
    );
    try {
      final minted = await _repository.claimDeposit(
        mintUrl: quote.mintUrl,
        quoteId: quote.quoteId,
      );
      if (minted > 0) {
        emitIfOpen(
          state.copyWith(
            phase: ZapSheetPhase.idle,
            snapshot: _repository.currentSnapshot,
            clearDepositQuote: true,
            depositStillPending: false,
          ),
        );
      } else {
        emitIfOpen(state.copyWith(depositStillPending: true));
      }
    } on Object {
      emitIfOpen(
        state.copyWith(
          hasError: true,
        ),
      );
    }
  }

  /// Cancels the inline deposit panel and returns to amount selection.
  void cancelInlineDeposit() {
    emit(
      state.copyWith(
        phase: ZapSheetPhase.idle,
        clearDepositQuote: true,
        depositStillPending: false,
        hasError: false,
      ),
    );
  }

  /// Resets a failed result back to the idle form (never offered for
  /// [PaymentOutcome.unknown]).
  void retryFromFailure() {
    if (state.lastResult?.outcome != PaymentOutcome.failed) return;
    emit(
      state.copyWith(
        phase: ZapSheetPhase.idle,
        clearLastResult: true,
        hasError: false,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _snapshotSubscription?.cancel();
    return super.close();
  }
}
