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

  /// Withdrawal or exported token redemption is pending confirmation.
  paymentPending,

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
    this.failure,
  });

  /// No feedback.
  static const WalletFeedback none = WalletFeedback(
    kind: WalletFeedbackKind.none,
  );

  /// Feedback category.
  final WalletFeedbackKind kind;

  /// Associated satoshi amount when applicable.
  final int amountSats;

  /// Typed cause of a payment failure, when available.
  final WalletPaymentFailure? failure;

  /// Whether there is an active feedback item to show.
  bool get hasMessage => kind != WalletFeedbackKind.none;

  /// Whether this feedback represents an error or warning.
  bool get isError =>
      kind == WalletFeedbackKind.error ||
      kind == WalletFeedbackKind.withdrawUncertain;

  @override
  List<Object?> get props => <Object?>[kind, amountSats, failure];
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

/// Requests an offline/mint preview of a BOLT11 withdrawal invoice before
/// spending ecash.
final class WalletWithdrawPreviewRequested extends WalletEvent {
  /// Creates a [WalletWithdrawPreviewRequested] event.
  const WalletWithdrawPreviewRequested({required this.bolt11, this.mintUrl});

  /// BOLT11 Lightning invoice.
  final String bolt11;

  /// Optional mint override.
  final String? mintUrl;

  @override
  List<Object?> get props => <Object?>[bolt11, mintUrl];
}

/// Clears any pending withdrawal preview when the sheet is edited or closed.
final class WalletWithdrawPreviewCleared extends WalletEvent {
  /// Creates a [WalletWithdrawPreviewCleared] event.
  const WalletWithdrawPreviewCleared();
}

/// Inspects a pasted Cashu token offline before contacting its mint.
final class WalletRedeemPreviewRequested extends WalletEvent {
  /// Creates a [WalletRedeemPreviewRequested] event.
  const WalletRedeemPreviewRequested(this.encodedToken);

  /// Encoded Cashu token string.
  final String encodedToken;

  @override
  List<Object?> get props => <Object?>[encodedToken];
}

/// Clears any pending token redeem preview when the sheet is edited or closed.
final class WalletRedeemPreviewCleared extends WalletEvent {
  /// Creates a [WalletRedeemPreviewCleared] event.
  const WalletRedeemPreviewCleared();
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

/// Checks whether the exported token has been redeemed.
final class WalletExportChecked extends WalletEvent {
  /// Creates a [WalletExportChecked] event.
  const WalletExportChecked();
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
    this.pendingWithdrawPreview,
    this.pendingRedeemPreview,
    this.isWithdrawOnly = false,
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

  /// Quoted BOLT11 withdrawal preview awaiting user confirmation.
  final MeltQuotePreview? pendingWithdrawPreview;

  /// Offline Cashu token preview awaiting user confirmation.
  final TokenRedeemPreview? pendingRedeemPreview;

  /// Whether the wallet is restricted to withdraw/export actions only
  /// (enforced accounts or protected minors with existing local funds).
  final bool isWithdrawOnly;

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
    MeltQuotePreview? pendingWithdrawPreview,
    bool clearPendingWithdrawPreview = false,
    TokenRedeemPreview? pendingRedeemPreview,
    bool clearPendingRedeemPreview = false,
    bool? isWithdrawOnly,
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
    pendingWithdrawPreview: clearPendingWithdrawPreview
        ? null
        : (pendingWithdrawPreview ?? this.pendingWithdrawPreview),
    pendingRedeemPreview: clearPendingRedeemPreview
        ? null
        : (pendingRedeemPreview ?? this.pendingRedeemPreview),
    isWithdrawOnly: isWithdrawOnly ?? this.isWithdrawOnly,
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
    pendingWithdrawPreview,
    pendingRedeemPreview,
    isWithdrawOnly,
    isBusy,
    feedback,
  ];
}

/// BLoC powering the Cashu wallet hub screen (`/wallet`).
class WalletBloc extends Bloc<WalletEvent, WalletState> {
  /// Creates a [WalletBloc].
  WalletBloc({
    required WalletRepository walletRepository,
    bool isWithdrawOnly = false,
  }) : _repository = walletRepository,
       super(
         WalletState(
           status: walletRepository.isEnabled
               ? WalletViewStatus.initial
               : WalletViewStatus.disabled,
           snapshot: walletRepository.currentSnapshot,
           isWithdrawOnly: isWithdrawOnly,
         ),
       ) {
    on<WalletStarted>(_onStarted);
    on<WalletRefreshRequested>(_onRefreshRequested);
    on<WalletDepositRequested>(_onDepositRequested);
    on<WalletDepositClaimRequested>(_onDepositClaimRequested);
    on<WalletDepositDismissed>(_onDepositDismissed);
    on<WalletRedeemPreviewRequested>(_onRedeemPreviewRequested);
    on<WalletRedeemPreviewCleared>(_onRedeemPreviewCleared);
    on<WalletRedeemTokenRequested>(_onRedeemTokenRequested);
    on<WalletExportTokenRequested>(_onExportTokenRequested);
    on<WalletExportChecked>(_onExportChecked);
    on<WalletWithdrawPreviewRequested>(_onWithdrawPreviewRequested);
    on<WalletWithdrawPreviewCleared>(_onWithdrawPreviewCleared);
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
      if (!state.isWithdrawOnly) {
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
              feedback: const WalletFeedback(kind: WalletFeedbackKind.error),
            ),
          );
          return;
        }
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
    } on Object {
      emit(
        state.copyWith(
          status: WalletViewStatus.ready,
          isBusy: false,
          feedback: const WalletFeedback(kind: WalletFeedbackKind.error),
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
    } on Object {
      emit(
        state.copyWith(
          isBusy: false,
          feedback: const WalletFeedback(kind: WalletFeedbackKind.error),
        ),
      );
    }
  }

  Future<void> _onDepositRequested(
    WalletDepositRequested event,
    Emitter<WalletState> emit,
  ) async {
    if (!_repository.isEnabled ||
        state.isWithdrawOnly ||
        event.amountSats <= 0) {
      return;
    }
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
    } on Object {
      emit(
        state.copyWith(
          isBusy: false,
          feedback: const WalletFeedback(kind: WalletFeedbackKind.error),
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
    } on Object {
      emit(
        state.copyWith(
          isBusy: false,
          feedback: const WalletFeedback(kind: WalletFeedbackKind.error),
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

  void _onRedeemPreviewRequested(
    WalletRedeemPreviewRequested event,
    Emitter<WalletState> emit,
  ) {
    final token = event.encodedToken.trim();
    if (!_repository.isEnabled || token.isEmpty) return;
    try {
      final preview = _repository.inspectTokenForRedeem(token);
      emit(
        state.copyWith(
          pendingRedeemPreview: preview,
          feedback: WalletFeedback.none,
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          clearPendingRedeemPreview: true,
          feedback: const WalletFeedback(
            kind: WalletFeedbackKind.error,
            failure: WalletPaymentFailure.invalidInput,
          ),
        ),
      );
    }
  }

  void _onRedeemPreviewCleared(
    WalletRedeemPreviewCleared event,
    Emitter<WalletState> emit,
  ) {
    if (state.pendingRedeemPreview == null) return;
    emit(state.copyWith(clearPendingRedeemPreview: true));
  }

  Future<void> _onRedeemTokenRequested(
    WalletRedeemTokenRequested event,
    Emitter<WalletState> emit,
  ) async {
    final token = event.encodedToken.trim();
    if (!_repository.isEnabled || token.isEmpty) return;
    emit(
      state.copyWith(
        isBusy: true,
        clearPendingRedeemPreview: true,
        feedback: WalletFeedback.none,
      ),
    );
    try {
      final amount = await _repository.redeemCashuToken(token);
      final history = await _safeFetchHistory();
      emit(
        state.copyWith(
          snapshot: _repository.currentSnapshot,
          history: history,
          clearExportedToken: _repository.pendingExportedToken == null,
          isBusy: false,
          feedback: WalletFeedback(
            kind: WalletFeedbackKind.tokenRedeemed,
            amountSats: amount,
          ),
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          isBusy: false,
          feedback: const WalletFeedback(kind: WalletFeedbackKind.error),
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
    } on Object {
      emit(
        state.copyWith(
          isBusy: false,
          feedback: const WalletFeedback(kind: WalletFeedbackKind.error),
        ),
      );
    }
  }

  Future<void> _onExportChecked(
    WalletExportChecked event,
    Emitter<WalletState> emit,
  ) async {
    emit(state.copyWith(isBusy: true, feedback: WalletFeedback.none));
    try {
      final spent = await _repository.checkExportedToken();
      emit(
        state.copyWith(
          isBusy: false,
          clearExportedToken: spent,
          feedback: spent
              ? WalletFeedback.none
              : const WalletFeedback(kind: WalletFeedbackKind.paymentPending),
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          isBusy: false,
          feedback: const WalletFeedback(kind: WalletFeedbackKind.error),
        ),
      );
    }
  }

  Future<void> _onWithdrawPreviewRequested(
    WalletWithdrawPreviewRequested event,
    Emitter<WalletState> emit,
  ) async {
    final bolt11 = event.bolt11.trim();
    if (!_repository.isEnabled || bolt11.isEmpty) return;
    emit(
      state.copyWith(
        isBusy: true,
        clearPendingWithdrawPreview: true,
        feedback: WalletFeedback.none,
      ),
    );
    try {
      final preview = await _repository.previewWithdrawInvoice(
        bolt11: bolt11,
        mintUrl: event.mintUrl,
      );
      emit(
        state.copyWith(
          pendingWithdrawPreview: preview,
          isBusy: false,
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          clearPendingWithdrawPreview: true,
          isBusy: false,
          feedback: const WalletFeedback(
            kind: WalletFeedbackKind.error,
            failure: WalletPaymentFailure.invalidInput,
          ),
        ),
      );
    }
  }

  void _onWithdrawPreviewCleared(
    WalletWithdrawPreviewCleared event,
    Emitter<WalletState> emit,
  ) {
    if (state.pendingWithdrawPreview == null) return;
    emit(state.copyWith(clearPendingWithdrawPreview: true));
  }

  Future<void> _onWithdrawInvoiceRequested(
    WalletWithdrawInvoiceRequested event,
    Emitter<WalletState> emit,
  ) async {
    final bolt11 = event.bolt11.trim();
    if (!_repository.isEnabled || bolt11.isEmpty) return;
    emit(
      state.copyWith(
        isBusy: true,
        clearPendingWithdrawPreview: true,
        feedback: WalletFeedback.none,
      ),
    );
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
          kind: WalletFeedbackKind.paymentPending,
          amountSats: result.amountSats,
        ),
        PaymentOutcome.unknown => WalletFeedback(
          kind: WalletFeedbackKind.withdrawUncertain,
          amountSats: result.amountSats,
        ),
        PaymentOutcome.failed => WalletFeedback(
          kind: WalletFeedbackKind.error,
          failure: result.failure,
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
    } on Object {
      emit(
        state.copyWith(
          isBusy: false,
          feedback: const WalletFeedback(kind: WalletFeedbackKind.error),
        ),
      );
    }
  }

  Future<void> _onAddMintRequested(
    WalletAddMintRequested event,
    Emitter<WalletState> emit,
  ) async {
    final mintUrl = event.mintUrl.trim();
    if (!_repository.isEnabled || state.isWithdrawOnly || mintUrl.isEmpty) {
      return;
    }
    emit(state.copyWith(isBusy: true, feedback: WalletFeedback.none));
    try {
      final snapshot = await _repository.addMint(mintUrl);
      emit(
        state.copyWith(
          snapshot: snapshot,
          isBusy: false,
          feedback: const WalletFeedback(kind: WalletFeedbackKind.mintAdded),
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          isBusy: false,
          feedback: const WalletFeedback(kind: WalletFeedbackKind.error),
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

  @override
  Future<void> close() async {
    await _snapshotSubscription?.cancel();
    return super.close();
  }
}
