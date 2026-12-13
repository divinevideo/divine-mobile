// ABOUTME: Domain models for Cashu NIP-60/61/57 wallet state and zap outcomes.
// ABOUTME: Pure Dart types with zero Flutter UI dependencies.

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// Nostr event kinds used by the Cashu wallet and zap protocols.
abstract final class WalletKind {
  /// NIP-09 event deletion.
  static const int deletion = 5;

  /// NIP-60 encrypted token proof event.
  static const int walletToken = 7375;

  /// NIP-60 encrypted spending history event.
  static const int walletHistory = 7376;

  /// NIP-61 Nutzap event.
  static const int nutzap = 9321;

  /// NIP-57 Lightning zap request (never published to relays).
  static const int zapRequest = 9734;

  /// NIP-57 Lightning zap receipt.
  static const int zapReceipt = 9735;

  /// NIP-65 relay list metadata.
  static const int relayList = 10002;

  /// NIP-61 public Nutzap receive info (replaceable).
  static const int nutzapInfo = 10019;

  /// NIP-60 encrypted wallet metadata (replaceable).
  static const int walletMetadata = 17375;

  /// NIP-98 HTTP auth event.
  static const int httpAuth = 27235;

  /// All wallet/zap signing kinds requested at sign-in (D3a).
  static const List<int> signInPermissionKinds = <int>[
    walletMetadata,
    nutzapInfo,
    walletToken,
    walletHistory,
    nutzap,
    zapRequest,
    deletion,
  ];
}

/// Shared preset zap amounts in satoshis (Decision D2).
const List<int> kZapPresetAmountsSats = <int>[21, 50, 100, 500, 1000];

/// Access posture for the Cashu wallet & Zap feature on the active account.
enum WalletAccessMode {
  /// Wallet is compiled out, unauthenticated, or unavailable.
  disabled,

  /// Full wallet & Zap access (deposit, withdraw, send/receive tokens, Zaps).
  full,

  /// Withdraw/export-only mode (for enforced accounts or accounts marked as
  /// protected minors after setting up a wallet so balances stay accessible).
  withdrawOnly,
}

/// Extracts a concise host display string for a Cashu mint URL so visually
/// similar URLs remain distinguishable in the UI.
String mintHostForDisplay(String mintUrl) {
  final uri = Uri.tryParse(mintUrl.trim());
  if (uri != null && uri.host.isNotEmpty) {
    return uri.hasPort ? '${uri.host}:${uri.port}' : uri.host;
  }
  return mintUrl.trim();
}

/// Balance summary for one `(mintUrl, unit)` proof bucket.
@immutable
class WalletUnitBalance extends Equatable {
  /// Creates a [WalletUnitBalance].
  const WalletUnitBalance({
    required this.mintUrl,
    required this.unit,
    required this.amount,
    required this.proofCount,
  });

  /// Normalized mint URL.
  final String mintUrl;

  /// Cashu unit (e.g. `sat`).
  final String unit;

  /// Deduplicated spendable balance in [unit].
  final int amount;

  /// Number of unspent proofs in this bucket.
  final int proofCount;

  @override
  List<Object?> get props => [mintUrl, unit, amount, proofCount];
}

/// Immutable snapshot of the active account's Cashu wallet state.
@immutable
class WalletSnapshot extends Equatable {
  /// Creates a [WalletSnapshot].
  const WalletSnapshot({
    required this.isEnabled,
    required this.isInitialized,
    this.walletPubkeyXOnly,
    this.mints = const <String>[],
    this.balances = const <WalletUnitBalance>[],
    this.lightningAddress,
    this.unsettledOperationCount = 0,
    this.nutzapsEnabled = false,
  });

  /// Snapshot returned when the wallet is compiled out or disabled.
  static const WalletSnapshot disabled = WalletSnapshot(
    isEnabled: false,
    isInitialized: false,
  );

  /// Whether the wallet feature is active for this build/account.
  final bool isEnabled;

  /// Whether the account has an initialized NIP-60 wallet (`17375`).
  final bool isInitialized;

  /// 64-char lowercase x-only wallet P2PK public key, if initialized.
  final String? walletPubkeyXOnly;

  /// Normalized mint URLs configured on this wallet.
  final List<String> mints;

  /// Spendable balances grouped by `(mintUrl, unit)`.
  final List<WalletUnitBalance> balances;

  /// Optional Lightning address (e.g. `name@divine.video`), or `null`.
  final String? lightningAddress;

  /// Number of unsettled pre-send WAL operations awaiting NUT-09 recovery.
  final int unsettledOperationCount;

  /// Whether NIP-61 `10019` publish and `9321` sending are enabled (D8).
  final bool nutzapsEnabled;

  /// Total `sat` balance across every mint holding proofs, including mints
  /// not in [mints].
  int get totalSats => balances
      .where((b) => b.unit == 'sat')
      .fold<int>(0, (sum, b) => sum + b.amount);

  @override
  List<Object?> get props => [
    isEnabled,
    isInitialized,
    walletPubkeyXOnly,
    mints,
    balances,
    lightningAddress,
    unsettledOperationCount,
    nutzapsEnabled,
  ];
}

/// Direction of a NIP-60 `7376` history entry.
enum WalletHistoryDirection {
  /// Incoming funds (deposit, redeemed nutzap, redeemed token).
  incoming,

  /// Outgoing funds (sent nutzap, Lightning zap melt, exported token).
  outgoing;

  /// Wire string stored in NIP-60 `7376` `"direction"` tag.
  String get wireValue => this == incoming ? 'in' : 'out';

  /// Parses wire value `"in"` / `"out"`.
  static WalletHistoryDirection? parse(String value) => switch (value) {
    'in' => WalletHistoryDirection.incoming,
    'out' => WalletHistoryDirection.outgoing,
    _ => null,
  };
}

/// Decrypted NIP-60 `7376` spending history record.
@immutable
class WalletHistoryEntry extends Equatable {
  /// Creates a [WalletHistoryEntry].
  const WalletHistoryEntry({
    required this.eventId,
    required this.direction,
    required this.amount,
    required this.unit,
    required this.createdAt,
    this.mintUrl,
    this.counterpartyPubkey,
    this.nutzapEventId,
    this.memo,
  });

  /// Event ID of the `7376` record (or synthetic local ID before publish).
  final String eventId;

  /// Direction (`in` or `out`).
  final WalletHistoryDirection direction;

  /// Amount in [unit].
  final int amount;

  /// Cashu unit (e.g. `sat`).
  final String unit;

  /// Unix timestamp in seconds.
  final int createdAt;

  /// Optional mint URL associated with this entry.
  final String? mintUrl;

  /// Optional sender/recipient Nostr pubkey.
  final String? counterpartyPubkey;

  /// Optional redeemed or sent `9321` Nutzap event ID.
  final String? nutzapEventId;

  /// Optional comment/memo.
  final String? memo;

  @override
  List<Object?> get props => [
    eventId,
    direction,
    amount,
    unit,
    createdAt,
    mintUrl,
    counterpartyPubkey,
    nutzapEventId,
    memo,
  ];
}

/// Result of attempting idempotent wallet initialization (`ensureInitialized`).
enum WalletInitStatus {
  /// Wallet was freshly created and saved.
  created,

  /// Existing wallet was found and adopted (local or relay).
  adopted,

  /// Wallet is disabled (compiled out or minor-gated).
  disabled,

  /// Signer does not support NIP-44 encryption/decryption.
  signerUnavailable,

  /// User or prompting signer declined the permission request (D3a).
  signerRefused,

  /// At least one required relay did not settle; aborted without creating.
  relayReadFailed,

  /// An existing `17375` could not be decrypted; aborted without overwriting.
  undecryptableExistingWallet,

  /// No default mint configured and no existing wallet found.
  noMintConfigured,
}

/// Result returned by [WalletInitResult].
@immutable
class WalletInitResult extends Equatable {
  /// Creates a [WalletInitResult].
  const WalletInitResult({
    required this.status,
    required this.snapshot,
    this.errorMessage,
  });

  /// High-level initialization outcome.
  final WalletInitStatus status;

  /// Latest wallet snapshot after the initialization attempt.
  final WalletSnapshot snapshot;

  /// Optional diagnostic detail (never containing secrets or keys).
  final String? errorMessage;

  /// Whether the wallet is ready to use.
  bool get isReady =>
      status == WalletInitStatus.created || status == WalletInitStatus.adopted;

  @override
  List<Object?> get props => [status, snapshot, errorMessage];
}

/// Target for sending a zap (either a kind `34236` video or a user profile).
@immutable
class ZapTarget extends Equatable {
  /// Creates a [ZapTarget].
  const ZapTarget({
    required this.recipientPubkey,
    this.videoEventId,
    this.videoAddressableCoord,
    this.videoKind,
    this.recipientLud16,
    this.recipientLud06,
  });

  /// 64-char lowercase hex Nostr pubkey of the recipient.
  final String recipientPubkey;

  /// Optional video event ID (`e` tag).
  final String? videoEventId;

  /// Optional video addressable coordinate (`34236:<pubkey>:<d-tag>`, `a` tag).
  final String? videoAddressableCoord;

  /// Optional target event kind (`34236`, `k` tag).
  final int? videoKind;

  /// Optional recipient Lightning address (`name@domain`).
  final String? recipientLud16;

  /// Optional recipient Bech32 LNURL (`lnurl1...`).
  final String? recipientLud06;

  /// Stable deduplication key for unsettled nutzap target locking.
  ///
  /// Uses the addressable coordinate when present so video edits do not
  /// change the lock key; falls back to event ID or recipient pubkey.
  String get targetLockKey {
    final coord = videoAddressableCoord;
    if (coord != null && coord.isNotEmpty) return 'a:$coord';
    final eventId = videoEventId;
    if (eventId != null && eventId.isNotEmpty) return 'e:$eventId';
    return 'p:${recipientPubkey.toLowerCase()}';
  }

  @override
  List<Object?> get props => [
    recipientPubkey,
    videoEventId,
    videoAddressableCoord,
    videoKind,
    recipientLud16,
    recipientLud06,
  ];
}

/// Payment rail selected for a zap.
enum ZapRail {
  /// NIP-61 Nutzap (`kind: 9321`) on a shared mint.
  nutzap,

  /// NIP-57 Lightning Zap (`kind: 9734` -> Cashu melt).
  lightningMelt,
}

/// Outcome of a payment attempt.
///
/// Callers must NEVER auto-retry or fall through to another rail on [unknown]
/// or [pending]. Only [failed] guarantees no funds left the wallet.
enum PaymentOutcome {
  /// Payment succeeded and was delivered/settled.
  paid,

  /// Payment definitely did not send funds (pre-flight error, mint refusal,
  /// or verified `UNPAID` melt quote + `UNSPENT` inputs).
  failed,

  /// Request left the device and outcome cannot be proven yet (e.g. melt
  /// network error or timeout).
  unknown,

  /// Nutzap lock/sign/publish is in progress or awaiting mint/relay recovery.
  pending,
}

/// A payment failure that the caller can explain without exposing server text.
enum WalletPaymentFailure {
  /// The selected mint cannot cover the payment and its fees.
  insufficientBalance,

  /// The recipient has no compatible wallet or Lightning address.
  recipientUnavailable,

  /// Sending Zaps or deposits is not permitted for this account posture.
  sendingDisabled,

  /// Pasted invoice, token, or mint URL is malformed or unsupported.
  invalidInput,
}

/// Result of sending a zap or melting a BOLT11 invoice.
@immutable
class ZapPaymentResult extends Equatable {
  /// Creates a [ZapPaymentResult].
  const ZapPaymentResult({
    required this.outcome,
    required this.amountSats,
    this.rail,
    this.feeSats = 0,
    this.eventId,
    this.paymentPreimage,
    this.errorMessage,
    this.failure,
    this.confirmationId,
  });

  /// Payment outcome (`paid`, `failed`, `unknown`, `pending`).
  final PaymentOutcome outcome;

  /// Actual amount paid in satoshis.
  final int amountSats;

  /// Rail used, if one was selected.
  final ZapRail? rail;

  /// Mint/routing fees paid in satoshis.
  final int feeSats;

  /// Published `9321` event ID (for Nutzaps) or `9734` ID (for melts).
  final String? eventId;

  /// Lightning payment preimage (for settled melts).
  final String? paymentPreimage;

  /// Diagnostic detail that may include a remote response. Keep out of UI.
  final String? errorMessage;

  /// Typed reason for a failed payment, when available.
  final WalletPaymentFailure? failure;

  /// Identifies a paid Zap until its result is acknowledged.
  final String? confirmationId;

  @override
  List<Object?> get props => [
    outcome,
    amountSats,
    rail,
    feeSats,
    eventId,
    paymentPreimage,
    errorMessage,
    failure,
    confirmationId,
  ];
}

/// Active Lightning deposit invoice awaiting payment.
@immutable
class DepositQuote extends Equatable {
  /// Creates a [DepositQuote].
  const DepositQuote({
    required this.mintUrl,
    required this.quoteId,
    required this.bolt11,
    required this.amountSats,
    required this.unit,
    this.expiresAt,
  });

  /// Normalized mint URL.
  final String mintUrl;

  /// Mint-assigned quote ID.
  final String quoteId;

  /// BOLT11 Lightning invoice string.
  final String bolt11;

  /// Deposit amount in satoshis.
  final int amountSats;

  /// Unit (`sat`).
  final String unit;

  /// Optional Unix expiry timestamp.
  final int? expiresAt;

  @override
  List<Object?> get props => [
    mintUrl,
    quoteId,
    bolt11,
    amountSats,
    unit,
    expiresAt,
  ];
}

/// Preview of a BOLT11 withdrawal obtained from a mint melt quote before
/// spending ecash, so the user sees exact amount and max fee reserve first.
@immutable
class MeltQuotePreview extends Equatable {
  /// Creates a [MeltQuotePreview].
  const MeltQuotePreview({
    required this.mintUrl,
    required this.quoteId,
    required this.bolt11,
    required this.amountSats,
    required this.feeReserveSats,
    this.unit = 'sat',
  });

  /// Normalized mint URL that quoted the melt.
  final String mintUrl;

  /// Mint-assigned melt quote ID.
  final String quoteId;

  /// Original BOLT11 invoice string.
  final String bolt11;

  /// Exact invoice amount in satoshis.
  final int amountSats;

  /// Mint's maximum fee reserve in satoshis (unspent fee returns as change).
  final int feeReserveSats;

  /// Cashu unit (`sat`).
  final String unit;

  /// Concise host label for display.
  String get mintHost => mintHostForDisplay(mintUrl);

  /// Total satoshis required upfront (`amountSats + feeReserveSats`).
  int get totalRequiredSats => amountSats + feeReserveSats;

  @override
  List<Object?> get props => [
    mintUrl,
    quoteId,
    bolt11,
    amountSats,
    feeReserveSats,
    unit,
  ];
}

/// Preview of a pasted Cashu bearer token before contacting its mint.
@immutable
class TokenRedeemPreview extends Equatable {
  /// Creates a [TokenRedeemPreview].
  const TokenRedeemPreview({
    required this.encodedToken,
    required this.mintUrl,
    required this.amountSats,
    required this.unit,
    required this.isConfiguredMint,
  });

  /// Trimmed encoded token (`cashuB...` or `cashuA...`).
  final String encodedToken;

  /// Normalized mint URL named in the token.
  final String mintUrl;

  /// Total token amount in [unit].
  final int amountSats;

  /// Cashu unit (`sat`).
  final String unit;

  /// Whether [mintUrl] is already in the user's configured mint list.
  final bool isConfiguredMint;

  /// Concise host label for display.
  String get mintHost => mintHostForDisplay(mintUrl);

  @override
  List<Object?> get props => [
    encodedToken,
    mintUrl,
    amountSats,
    unit,
    isConfiguredMint,
  ];
}

/// One mint entry parsed from a NIP-61 kind `10019` event.
@immutable
class NutzapMintEntry extends Equatable {
  /// Creates a [NutzapMintEntry].
  const NutzapMintEntry({
    required this.rawUrl,
    required this.normalizedUrl,
    required this.units,
  });

  /// Verbatim mint URL string from the recipient's `10019` tag (echoed
  /// verbatim in outgoing `9321` `u` tag per Section 2.1).
  final String rawUrl;

  /// Client-normalized mint URL used for HTTP calls and comparisons.
  final String normalizedUrl;

  /// Declared units (defaults to `['sat']` if omitted).
  final List<String> units;

  @override
  List<Object?> get props => [rawUrl, normalizedUrl, units];
}

/// Parsed NIP-61 kind `10019` Nutzap receive info.
@immutable
class NutzapReceiveInfo extends Equatable {
  /// Creates a [NutzapReceiveInfo].
  const NutzapReceiveInfo({
    required this.pubkeyXOnly,
    required this.lockPubkey,
    required this.mints,
    required this.relays,
  });

  /// 64-char lowercase x-only wallet pubkey for ownership checks.
  final String pubkeyXOnly;

  /// 66-char lowercase compressed (`02`/`03`) lock pubkey for NUT-11 `data`.
  final String lockPubkey;

  /// Valid mints advertised in `10019`.
  final List<NutzapMintEntry> mints;

  /// Relay URLs advertised in `10019`.
  final List<String> relays;

  /// Finds a mint entry matching [normalizedMintUrl] and [unit], or `null`.
  NutzapMintEntry? findMint(String normalizedMintUrl, {String unit = 'sat'}) {
    for (final entry in mints) {
      if (entry.normalizedUrl == normalizedMintUrl &&
          entry.units.contains(unit.toLowerCase())) {
        return entry;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [pubkeyXOnly, lockPubkey, mints, relays];
}

/// Verified counted zap receipt (`9321` Nutzap or `9735` Lightning zap).
@immutable
class VerifiedZapReceipt extends Equatable {
  /// Creates a [VerifiedZapReceipt].
  const VerifiedZapReceipt({
    required this.eventId,
    required this.rail,
    required this.senderPubkey,
    required this.recipientPubkey,
    required this.amountSats,
    required this.createdAt,
    this.comment = '',
    this.mintUrl,
    this.targetEventId,
    this.targetAddress,
  });

  /// Event ID of the `9321` or `9735` event.
  final String eventId;

  /// Rail (`nutzap` or `lightningMelt`).
  final ZapRail rail;

  /// Sender's Nostr pubkey.
  final String senderPubkey;

  /// Recipient's Nostr pubkey.
  final String recipientPubkey;

  /// Verified satoshi amount.
  final int amountSats;

  /// Unix timestamp in seconds.
  final int createdAt;

  /// Optional zap message/comment.
  final String comment;

  /// Normalized mint URL (for Nutzaps).
  final String? mintUrl;

  /// Optional target event ID (`e` tag).
  final String? targetEventId;

  /// Optional target addressable coordinate (`a` tag).
  final String? targetAddress;

  @override
  List<Object?> get props => [
    eventId,
    rail,
    senderPubkey,
    recipientPubkey,
    amountSats,
    createdAt,
    comment,
    mintUrl,
    targetEventId,
    targetAddress,
  ];
}
