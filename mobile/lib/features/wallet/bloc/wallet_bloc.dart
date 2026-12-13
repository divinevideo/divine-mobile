// ABOUTME: BLoC managing Cashu wallet hub state, deposits, redeems, and melts.
// ABOUTME: Pure state management layer; depends only on WalletRepository.

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:wallet_repository/wallet_repository.dart';

/// Lifecycle status of [WalletBloc].
enum WalletViewStatus {
  /// Initial state before [WalletStarted].
  initial,

  /// Wallet is disabled (compile-time or minor clearance).
  disabled,

  /// Initial load / wallet initialization in progress.
  loading,

  /// Wallet is initialized and ready.
  ready,

  /// Wallet initialization requires user-initiated signer approval.
  needsApproval,
}

/// Typed outcome feedback emitted after a wallet action completes.
enum WalletFeedbackKind {
  /// No active feedback.
  none,

  /// Deposit invoice paid and ecash minted.
  depositClaimed,

  /// Deposit invoice is still unpaid on the mint.
  depositPending,

  /// Cashu bearer token redeemed into local balance.
  tokenRedeemed,

  /// Cashu bearer token exported for sharing.
  tokenExported,

  /// BOLT11 withdrawal paid.
  withdrawPaid,

  /// BOLT11 withdrawal status is uncertain (do not blindly retry).
  withdrawUncertain,

  /// BOLT11 withdrawal is pending confirmation.
  withdrawPending,

  /// New mint added to the wallet.
  mintAdded,

  /// Operation failed with an error.
  error,
}

/// Transient action feedback for the wallet hub UI.
class WalletFeedback extends Equatable {
  /// Creates a [WalletFeedback].
  const WalletFeedback({
    required this.kind,
    this.amountSats = 0,
    this.detail,
  });

  /// No feedback.
  static const WalletFeedback none = WalletFeedback(
    kind: WalletFeedbackKind.none,
  );

  /// Feedback category.
  final WalletFeedbackKind kind;

  /// Associated satoshi amount when applicable.
  final int amountSats;

  /// Optional non-sensitive error or detail message.
  final String? detail;

  /// Whether there is an active feedback item to show.
  bool get hasMessage => kind != WalletFeedbackKind.none;

  /// Whether this feedback represents an error or warning.
  bool get isError =>
      kind == WalletFeedbackKind.error ||
      kind == WalletFeedbackKind.withdrawUncertain;

  @override
  List<Object?> get props => <Object?>[kind, amountSats, detail];
}

/// Base event for [WalletBloc].
sealed class WalletEvent extends Equatable {
  const WalletEvent();

  @override
  bool get stringify => false;

  @override
  List<Object?> get props => const <Object?>[];
}

/// Initializes the wallet hub and subscribes to live snapshot updates.
final class WalletStarted extends WalletEvent {
  /// Creates a [WalletStarted] event.
  const WalletStarted();
}

/// Refreshes balance, pending WAL recovery, nutzaps, and history.
final class WalletRefreshRequested extends WalletEvent {
  /// Creates a [WalletRefreshRequested] event.
  const WalletRefreshRequested();
}

/// Requests a new BOLT11 deposit quote.
final class WalletDepositRequested extends WalletEvent {
  /// Creates a [WalletDepositRequested] event.
  const WalletDepositRequested({required this.amountSats, this.mintUrl});

  /// Deposit amount in satoshis.
  final int amountSats;

  /// Optional mint override.
  final String? mintUrl;

  @override
  List<Object?> get props => <Object?>[amountSats, mintUrl];
}

/// Checks and claims the currently active deposit quote.
final class WalletDepositClaimRequested extends WalletEvent {
  /// Creates a [WalletDepositClaimRequested] event.
  const WalletDepositClaimRequested();
}

/// Dismisses the active deposit invoice panel.
final class WalletDepositDismissed extends WalletEvent {
  /// Creates a [WalletDepositDismissed] event.
  const WalletDepositDismissed();
}

/// Redeems a pasted `cashuB` or `cashuA` bearer token.
final class WalletRedeemTokenRequested extends WalletEvent {
  /// Creates a [WalletRedeemTokenRequested] event.
  const WalletRedeemTokenRequested(this.encodedToken);

  /// Encoded Cashu token string.
  final String encodedToken;

  @override
  List<Object?> get props => <Object?>[encodedToken];
}

/// Exports [amountSats] as a `cashuB` bearer token.
final class WalletExportTokenRequested extends WalletEvent {
  /// Creates a [WalletExportTokenRequested] event.
  const WalletExportTokenRequested({
    required this.amountSats,
    this.mintUrl,
    this.memo,
  });

  /// Amount to export in satoshis.
  final int amountSats;

  /// Optional mint override.
  final String? mintUrl;

  /// Optional memo string.
  final String? memo;

  @override
  List<Object?> get props => <Object?>[amountSats, mintUrl, memo];
}

/// Clears the displayed exported `cashuB` token.
final class WalletExportCleared extends WalletEvent {
  /// Creates a [WalletExportCleared] event.
  const WalletExportCleared();
}

/// Pays an external BOLT11 invoice by melting ecash.
final class WalletWithdrawInvoiceRequested extends WalletEvent {
  /// Creates a [WalletWithdrawInvoiceRequested] event.
  const WalletWithdrawInvoiceRequested({required this.bolt11, this.mintUrl});

  /// BOLT11 Lightning invoice.
  final String bolt11;

  /// Optional mint override.
  final String? mintUrl;

  @override
  List<Object?> get props => <Object?>[bolt11, mintUrl];
}

/// Adds a new Cashu mint URL to the wallet.
final class WalletAddMintRequested extends WalletEvent {
  /// Creates a [WalletAddMintRequested] event.
  const WalletAddMintRequested(this.mintUrl);

  /// Mint base URL.
  final String mintUrl;

  @override
  List<Object?> get props => <Object?>[mintUrl];
}

/// Clears transient feedback after display.
final class WalletFeedbackCleared extends WalletEvent {
  /// Creates a [WalletFeedbackCleared] event.
  const WalletFeedbackCleared();
}

final class _WalletSnapshotUpdated extends WalletEvent {
  const _WalletSnapshotUpdated(this.snapshot);

  final WalletSnapshot snapshot;

  @override
  List<Object?> get props => <Object?>[snapshot];
}

/// Immutable UI state for the wallet hub screen.
class WalletState extends Equatable {
  /// Creates a [WalletState].
  const WalletState({
    this.status = WalletViewStatus.initial,
    this.snapshot = WalletSnapshot.disabled,
    this.history = const <WalletHistoryEntry>[],
    this.activeDepositQuote,
    this.exportedToken,
    this.isBusy = false,
    this.feedback = WalletFeedback.none,
  });

  @override
  bool get stringify => false;

  /// High-level screen status.
  final WalletViewStatus status;

  /// Latest immutable [WalletSnapshot].
  final WalletSnapshot snapshot;

  /// Recent NIP-60 `7376` history entries.
  final List<WalletHistoryEntry> history;

  /// Currently open BOLT11 deposit quote awaiting payment, if any.
  final DepositQuote? activeDepositQuote;

  /// Most recently exported `cashuB` bearer token, if any.
  final String? exportedToken;

  /// Whether a network or mint mutation is currently in progress.
  final bool isBusy;

  /// Transient feedback banner/snackbar.
  final WalletFeedback feedback;

  /// Returns a copy with updated fields.
  WalletState copyWith({
    WalletViewStatus? status,
    WalletSnapshot? snapshot,
    List<WalletHistoryEntry>? history,
    DepositQuote? activeDepositQuote,
    bool clearActiveDepositQuote = false,
    String? exportedToken,
    bool clearExportedToken = false,
    bool? isBusy,
    WalletFeedback? feedback,
  }) => WalletState(
    status: status ?? this.status,
    snapshot: snapshot ?? this.snapshot,
    history: history ?? this.history,
    activeDepositQuote: clearActiveDepositQuote
        ? null
        : (activeDepositQuote ?? this.activeDepositQuote),
    exportedToken: clearExportedToken
        ? null
        : (exportedToken ?? this.exportedToken),
    isBusy: isBusy ?? this.isBusy,
    feedback: feedback ?? this.feedback,
  );

  @override
  List<Object?> get props => <Object?>[
    status,
    snapshot,
    history,
    activeDepositQuote,
    exportedToken,
    isBusy,
    feedback,
  ];
}

/// BLoC powering the Cashu wallet hub screen (`/wallet`).
class WalletBloc extends Bloc<WalletEvent, WalletState> {
  /// Creates a [WalletBloc].
  WalletBloc({required WalletRepository walletRepository})
    : _repository = walletRepository,
      super(
        WalletState(
          status: walletRepository.isEnabled
              ? WalletViewStatus.initial
              : WalletViewStatus.disabled,
          snapshot: walletRepository.currentSnapshot,
        ),
      ) {
    on<WalletStarted>(_onStarted);
    on<WalletRefreshRequested>(_onRefreshRequested);
    on<WalletDepositRequested>(_onDepositRequested);
    on<WalletDepositClaimRequested>(_onDepositClaimRequested);
    on<WalletDepositDismissed>(_onDepositDismissed);
    on<WalletRedeemTokenRequested>(_onRedeemTokenRequested);
    on<WalletExportTokenRequested>(_onExportTokenRequested);
    on<WalletExportCleared>(_onExportCleared);
    on<WalletWithdrawInvoiceRequested>(_onWithdrawInvoiceRequested);
    on<WalletAddMintRequested>(_onAddMintRequested);
    on<WalletFeedbackCleared>(_onFeedbackCleared);
    on<_WalletSnapshotUpdated>(_onSnapshotUpdated);
  }

  final WalletRepository _repository;
  StreamSubscription<WalletSnapshot>? _snapshotSubscription;

  Future<void> _onStarted(
    WalletStarted event,
    Emitter<WalletState> emit,
  ) async {
    if (!_repository.isEnabled) {
      emit(
        state.copyWith(
          status: WalletViewStatus.disabled,
          snapshot: WalletSnapshot.disabled,
        ),
      );
      return;
    }

    await _snapshotSubscription?.cancel();
    _snapshotSubscription = _repository.snapshotStream.listen(
      (snapshot) => addIfOpen(_WalletSnapshotUpdated(snapshot)),
    );

    emit(
      state.copyWith(
        status: WalletViewStatus.loading,
        snapshot: _repository.currentSnapshot,
        isBusy: true,
        feedback: WalletFeedback.none,
      ),
    );

    try {
      final initResult = await _repository.ensureInitialized(
        userInitiated: true,
      );
      if (initResult.status == WalletInitStatus.disabled) {
        emit(
          state.copyWith(
            status: WalletViewStatus.disabled,
            snapshot: initResult.snapshot,
            isBusy: false,
          ),
        );
        return;
      }
      if (initResult.status == WalletInitStatus.signerRefused) {
        emit(
          state.copyWith(
            status: WalletViewStatus.needsApproval,
            snapshot: initResult.snapshot,
            isBusy: false,
          ),
        );
        return;
      }
      if (!initResult.isReady) {
        emit(
          state.copyWith(
            status: WalletViewStatus.ready,
            snapshot: initResult.snapshot,
            isBusy: false,
            feedback: WalletFeedback(
              kind: WalletFeedbackKind.error,
              detail: initResult.errorMessage,
            ),
          ),
        );
        return;
      }

      final refreshed = await _repository.refresh();
      final history = await _safeFetchHistory();
      emit(
        state.copyWith(
          status: WalletViewStatus.ready,
          snapshot: refreshed,
          exportedToken: _repository.pendingExportedToken,
          history: history,
          isBusy: false,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          status: WalletViewStatus.ready,
          isBusy: false,
          feedback: WalletFeedback(
            kind: WalletFeedbackKind.error,
            detail: _friendlyError(error),
          ),
        ),
      );
    }
  }

  Future<void> _onRefreshRequested(
    WalletRefreshRequested event,
    Emitter<WalletState> emit,
  ) async {
    if (!_repository.isEnabled) return;
    emit(state.copyWith(isBusy: true, feedback: WalletFeedback.none));
    try {
      final snapshot = await _repository.refresh();
      final history = await _safeFetchHistory();
      emit(
        state.copyWith(
          status: WalletViewStatus.ready,
          snapshot: snapshot,
          history: history,
          isBusy: false,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          isBusy: false,
          feedback: WalletFeedback(
            kind: WalletFeedbackKind.error,
            detail: _friendlyError(error),
          ),
        ),
      );
    }
  }

  Future<void> _onDepositRequested(
    WalletDepositRequested event,
    Emitter<WalletState> emit,
  ) async {
    if (!_repository.isEnabled || event.amountSats <= 0) return;
    emit(state.copyWith(isBusy: true, feedback: WalletFeedback.none));
    try {
      final quote = await _repository.createDepositQuote(
        amountSats: event.amountSats,
        mintUrl: event.mintUrl,
      );
      emit(
        state.copyWith(
          activeDepositQuote: quote,
          isBusy: false,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          isBusy: false,
          feedback: WalletFeedback(
            kind: WalletFeedbackKind.error,
            detail: _friendlyError(error),
          ),
        ),
      );
    }
  }

  Future<void> _onDepositClaimRequested(
    WalletDepositClaimRequested event,
    Emitter<WalletState> emit,
  ) async {
    final quote = state.activeDepositQuote;
    if (!_repository.isEnabled || quote == null) return;
    emit(state.copyWith(isBusy: true, feedback: WalletFeedback.none));
    try {
      final minted = await _repository.claimDeposit(
        mintUrl: quote.mintUrl,
        quoteId: quote.quoteId,
      );
      if (minted > 0) {
        final history = await _safeFetchHistory();
        emit(
          state.copyWith(
            snapshot: _repository.currentSnapshot,
            history: history,
            clearActiveDepositQuote: true,
            isBusy: false,
            feedback: WalletFeedback(
              kind: WalletFeedbackKind.depositClaimed,
              amountSats: minted,
            ),
          ),
        );
      } else {
        emit(
          state.copyWith(
            isBusy: false,
            feedback: const WalletFeedback(
              kind: WalletFeedbackKind.depositPending,
            ),
          ),
        );
      }
    } on Object catch (error) {
      emit(
        state.copyWith(
          isBusy: false,
          feedback: WalletFeedback(
            kind: WalletFeedbackKind.error,
            detail: _friendlyError(error),
          ),
        ),
      );
    }
  }

  void _onDepositDismissed(
    WalletDepositDismissed event,
    Emitter<WalletState> emit,
  ) {
    emit(state.copyWith(clearActiveDepositQuote: true));
  }

  Future<void> _onRedeemTokenRequested(
    WalletRedeemTokenRequested event,
    Emitter<WalletState> emit,
  ) async {
    final token = event.encodedToken.trim();
    if (!_repository.isEnabled || token.isEmpty) return;
    emit(state.copyWith(isBusy: true, feedback: WalletFeedback.none));
    try {
      final amount = await _repository.redeemCashuToken(token);
      final history = await _safeFetchHistory();
      emit(
        state.copyWith(
          snapshot: _repository.currentSnapshot,
          history: history,
          isBusy: false,
          feedback: WalletFeedback(
            kind: WalletFeedbackKind.tokenRedeemed,
            amountSats: amount,
          ),
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          isBusy: false,
          feedback: WalletFeedback(
            kind: WalletFeedbackKind.error,
            detail: _friendlyError(error),
          ),
        ),
      );
    }
  }

  Future<void> _onExportTokenRequested(
    WalletExportTokenRequested event,
    Emitter<WalletState> emit,
  ) async {
    if (!_repository.isEnabled || event.amountSats <= 0) return;
    emit(state.copyWith(isBusy: true, feedback: WalletFeedback.none));
    try {
      final token = await _repository.exportCashuToken(
        amountSats: event.amountSats,
        mintUrl: event.mintUrl,
        memo: event.memo,
      );
      final history = await _safeFetchHistory();
      emit(
        state.copyWith(
          snapshot: _repository.currentSnapshot,
          history: history,
          exportedToken: token,
          isBusy: false,
          feedback: WalletFeedback(
            kind: WalletFeedbackKind.tokenExported,
            amountSats: event.amountSats,
          ),
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          isBusy: false,
          feedback: WalletFeedback(
            kind: WalletFeedbackKind.error,
            detail: _friendlyError(error),
          ),
        ),
      );
    }
  }

  Future<void> _onExportCleared(
    WalletExportCleared event,
    Emitter<WalletState> emit,
  ) async {
    try {
      await _repository.dismissExportedToken();
      emit(state.copyWith(clearExportedToken: true));
    } on Exception {
      emit(
        state.copyWith(
          feedback: const WalletFeedback(kind: WalletFeedbackKind.error),
        ),
      );
    }
  }

  Future<void> _onWithdrawInvoiceRequested(
    WalletWithdrawInvoiceRequested event,
    Emitter<WalletState> emit,
  ) async {
    final bolt11 = event.bolt11.trim();
    if (!_repository.isEnabled || bolt11.isEmpty) return;
    emit(state.copyWith(isBusy: true, feedback: WalletFeedback.none));
    try {
      final result = await _repository.meltToInvoice(
        bolt11: bolt11,
        mintUrl: event.mintUrl,
      );
      final history = await _safeFetchHistory();
      final feedback = switch (result.outcome) {
        PaymentOutcome.paid => WalletFeedback(
          kind: WalletFeedbackKind.withdrawPaid,
          amountSats: result.amountSats,
        ),
        PaymentOutcome.pending => WalletFeedback(
          kind: WalletFeedbackKind.withdrawPending,
          amountSats: result.amountSats,
        ),
        PaymentOutcome.unknown => WalletFeedback(
          kind: WalletFeedbackKind.withdrawUncertain,
          amountSats: result.amountSats,
          detail: result.errorMessage,
        ),
        PaymentOutcome.failed => WalletFeedback(
          kind: WalletFeedbackKind.error,
          detail: result.errorMessage,
        ),
      };
      emit(
        state.copyWith(
          snapshot: _repository.currentSnapshot,
          history: history,
          isBusy: false,
          feedback: feedback,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          isBusy: false,
          feedback: WalletFeedback(
            kind: WalletFeedbackKind.error,
            detail: _friendlyError(error),
          ),
        ),
      );
    }
  }

  Future<void> _onAddMintRequested(
    WalletAddMintRequested event,
    Emitter<WalletState> emit,
  ) async {
    final mintUrl = event.mintUrl.trim();
    if (!_repository.isEnabled || mintUrl.isEmpty) return;
    emit(state.copyWith(isBusy: true, feedback: WalletFeedback.none));
    try {
      final snapshot = await _repository.addMint(mintUrl);
      emit(
        state.copyWith(
          snapshot: snapshot,
          isBusy: false,
          feedback: WalletFeedback(
            kind: WalletFeedbackKind.mintAdded,
            detail: mintUrl,
          ),
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          isBusy: false,
          feedback: WalletFeedback(
            kind: WalletFeedbackKind.error,
            detail: _friendlyError(error),
          ),
        ),
      );
    }
  }

  void _onFeedbackCleared(
    WalletFeedbackCleared event,
    Emitter<WalletState> emit,
  ) {
    emit(state.copyWith(feedback: WalletFeedback.none));
  }

  void _onSnapshotUpdated(
    _WalletSnapshotUpdated event,
    Emitter<WalletState> emit,
  ) {
    emit(state.copyWith(snapshot: event.snapshot));
  }

  Future<List<WalletHistoryEntry>> _safeFetchHistory() async {
    try {
      return await _repository.fetchHistory();
    } on Object {
      return state.history;
    }
  }

  String _friendlyError(Object error) {
    if (error is FormatException) return error.message;
    if (error is StateError) return error.message;
    return error.toString();
  }

  @override
  Future<void> close() async {
    await _snapshotSubscription?.cancel();
    return super.close();
  }
}
