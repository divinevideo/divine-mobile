// ABOUTME: Abstract WalletRepository and DisabledWalletRepository stub.
// ABOUTME: Keeps iOS/macOS and disabled builds zero-cost via compile-time DI.

import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:wallet_repository/src/models/wallet_models.dart';

/// Pure-Dart repository contract for Cashu NIP-60/61/57 wallet operations.
abstract class WalletRepository {
  /// Whether the wallet is enabled in this build and for this account.
  bool get isEnabled;

  /// Stream of immutable [WalletSnapshot] updates.
  Stream<WalletSnapshot> get snapshotStream;

  /// Latest synchronous snapshot.
  WalletSnapshot get currentSnapshot;

  /// Idempotently initializes or adopts the account's NIP-60 wallet (`17375`)
  /// and (when D8 nutzaps are enabled) NIP-61 receive info (`10019`).
  Future<WalletInitResult> ensureInitialized({bool userInitiated = false});

  /// Refreshes wallet state: recovers unsettled pre-send WAL operations via
  /// NUT-09, claims paid deposit quotes, reconciles spent proofs via NUT-07,
  /// syncs `7375` token events,
  /// collects incoming `9321` nutzaps, and collects D14 Lightning-address
  /// quotes.
  Future<WalletSnapshot> refresh();

  /// Adds a mint URL after verifying NUT-09 restore support and an active
  /// `00`/`01` `sat` keyset.
  Future<WalletSnapshot> addMint(String mintUrl);

  /// Creates a Lightning deposit invoice (`POST /v1/mint/quote/bolt11`).
  Future<DepositQuote> createDepositQuote({
    required int amountSats,
    String? mintUrl,
  });

  /// Checks and mints a paid deposit quote, storing proofs locally and in
  /// NIP-60 `7375`.
  ///
  /// Returns the confirmed satoshi amount (`0` if unpaid or still settling).
  Future<int> claimDeposit({
    required String mintUrl,
    required String quoteId,
  });

  /// Redeems a pasted `cashuB` (CBOR v4) or `cashuA` (v3) token string into
  /// fresh proofs on the token's mint.
  ///
  /// Returns the redeemed satoshi amount.
  Future<int> redeemCashuToken(String encodedToken);

  /// Parses a pasted Cashu token locally without contacting its mint so the UI
  /// can preview amount, mint host, and whether the mint is already trusted.
  TokenRedeemPreview inspectTokenForRedeem(String encodedToken);

  /// Exports [amountSats] as a `cashuB` (CBOR v4) bearer token string.
  Future<String> exportCashuToken({
    required int amountSats,
    String? mintUrl,
    String? memo,
  });

  /// Last exported token awaiting confirmed redemption, if any.
  String? get pendingExportedToken;

  /// Returns whether there is no outstanding export, clearing the local copy
  /// only after the mint confirms that every proof has been spent.
  Future<bool> checkExportedToken();

  /// Requests a melt quote preview for [bolt11] without spending ecash so the
  /// user can confirm exact amount and max fee reserve before paying.
  Future<MeltQuotePreview> previewWithdrawInvoice({
    required String bolt11,
    String? mintUrl,
  });

  /// Melts ecash to pay an arbitrary BOLT11 Lightning invoice (withdraw).
  Future<ZapPaymentResult> meltToInvoice({
    required String bolt11,
    String? mintUrl,
  });

  /// Retracts public receiving endpoints (D14 Lightning address registration
  /// and NIP-61 kind `10019` receive advertisement) while keeping local proofs
  /// intact for withdrawal/export. Unconfirmed retractions throw so the
  /// caller can retry.
  ///
  /// Background callers leave [allowInteractiveSigner] `false` so external
  /// signers (NIP-46 / Amber) are never prompted unsolicited; explicit
  /// user-initiated retries pass `true` (and optionally
  /// [canUseInteractiveSigner] to bind interactive prompting to the initiating
  /// foreground session) to complete pending retraction. Callers may pass
  /// [isRetractionActive] so a superseded or invalidated retraction aborts
  /// without sending a late Lightning deletion or kind `5` event, and
  /// [isLightningAddressRetracted] / [onLightningAddressRetracted] so retries
  /// after a partial retraction skip an already-completed Lightning address
  /// deletion.
  Future<void> retractReceiveEndpoints({
    bool allowInteractiveSigner = false,
    bool Function()? canUseInteractiveSigner,
    bool Function()? isRetractionActive,
    bool Function()? isLightningAddressRetracted,
    void Function()? onLightningAddressRetracted,
  });

  /// Explicitly claims a single incoming NIP-61 kind `9321` Nutzap event by
  /// hand (e.g., from a blocked sender skipped by automatic collection).
  Future<int> claimNutzapEvent(Event nutzapEvent);

  /// Looks up the previous unacknowledged or unsettled Zap without sending a
  /// new payment.
  Future<ZapPaymentResult?> resumeZap(ZapTarget target);

  /// Acknowledges the paid Zap currently displayed to the user.
  Future<void> acknowledgeZap(ZapTarget target, String confirmationId);

  /// Sends a zap to [target], automatically picking same-mint NIP-61 Nutzap
  /// (`9321`) when available or falling back to NIP-57 Lightning Zap melt.
  Future<ZapPaymentResult> sendZap({
    required ZapTarget target,
    required int amountSats,
    String comment = '',
  });

  /// Fetches recent decrypted NIP-60 `7376` history entries.
  Future<List<WalletHistoryEntry>> fetchHistory({int limit = 50});

  /// Clears in-memory and local persisted state for logout / account switch.
  Future<void> clearLocalState();

  /// Disposes stream controllers and owned HTTP clients.
  Future<void> dispose();
}

/// Zero-dependency no-op [WalletRepository] wired when `!kZapWalletCompiled`
/// (iOS, macOS, Google Play AAB) or for protected-minor accounts.
class DisabledWalletRepository implements WalletRepository {
  /// Creates a [DisabledWalletRepository].
  const DisabledWalletRepository();

  @override
  String? get pendingExportedToken => null;

  @override
  Future<bool> checkExportedToken() async => true;

  @override
  bool get isEnabled => false;

  @override
  Stream<WalletSnapshot> get snapshotStream =>
      const Stream<WalletSnapshot>.empty();

  @override
  WalletSnapshot get currentSnapshot => WalletSnapshot.disabled;

  @override
  Future<WalletInitResult> ensureInitialized({
    bool userInitiated = false,
  }) async => const WalletInitResult(
    status: WalletInitStatus.disabled,
    snapshot: WalletSnapshot.disabled,
  );

  @override
  Future<WalletSnapshot> refresh() async => WalletSnapshot.disabled;

  @override
  Future<WalletSnapshot> addMint(String mintUrl) async =>
      WalletSnapshot.disabled;

  @override
  Future<DepositQuote> createDepositQuote({
    required int amountSats,
    String? mintUrl,
  }) => Future<DepositQuote>.error(
    StateError('Wallet is disabled in this build'),
  );

  @override
  Future<int> claimDeposit({
    required String mintUrl,
    required String quoteId,
  }) async => 0;

  @override
  Future<int> redeemCashuToken(String encodedToken) => Future<int>.error(
    StateError('Wallet is disabled in this build'),
  );

  @override
  TokenRedeemPreview inspectTokenForRedeem(String encodedToken) =>
      throw StateError('Wallet is disabled in this build');

  @override
  Future<String> exportCashuToken({
    required int amountSats,
    String? mintUrl,
    String? memo,
  }) => Future<String>.error(
    StateError('Wallet is disabled in this build'),
  );

  @override
  Future<MeltQuotePreview> previewWithdrawInvoice({
    required String bolt11,
    String? mintUrl,
  }) => Future<MeltQuotePreview>.error(
    StateError('Wallet is disabled in this build'),
  );

  @override
  Future<ZapPaymentResult> meltToInvoice({
    required String bolt11,
    String? mintUrl,
  }) async => const ZapPaymentResult(
    outcome: PaymentOutcome.failed,
    amountSats: 0,
    errorMessage: 'Wallet is disabled in this build',
  );

  @override
  Future<void> retractReceiveEndpoints({
    bool allowInteractiveSigner = false,
    bool Function()? canUseInteractiveSigner,
    bool Function()? isRetractionActive,
    bool Function()? isLightningAddressRetracted,
    void Function()? onLightningAddressRetracted,
  }) async {}

  @override
  Future<int> claimNutzapEvent(Event nutzapEvent) async => 0;

  @override
  Future<ZapPaymentResult?> resumeZap(ZapTarget target) async => null;

  @override
  Future<void> acknowledgeZap(ZapTarget target, String confirmationId) async {}

  @override
  Future<ZapPaymentResult> sendZap({
    required ZapTarget target,
    required int amountSats,
    String comment = '',
  }) async => const ZapPaymentResult(
    outcome: PaymentOutcome.failed,
    amountSats: 0,
    errorMessage: 'Wallet is disabled in this build',
  );

  @override
  Future<List<WalletHistoryEntry>> fetchHistory({int limit = 50}) async =>
      const <WalletHistoryEntry>[];

  @override
  Future<void> clearLocalState() async {}

  @override
  Future<void> dispose() async {}
}
