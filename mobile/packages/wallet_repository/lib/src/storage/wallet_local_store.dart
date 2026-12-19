// ABOUTME: Pure-Dart local WAL storage contract for Cashu wallet state.
// ABOUTME: Persists pre-send blinded outputs, proofs, retired keys, and caches.

import 'dart:convert';

import 'package:cashu_client/cashu_client.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:wallet_repository/src/models/wallet_models.dart';
import 'package:wallet_repository/src/protocols/nip60_codec.dart';

/// Kind of in-flight mint operation tracked in the pre-send WAL for NUT-09
/// crash/lost-response recovery.
enum PendingOperationKind {
  /// Minting a standard Lightning deposit quote (`POST /v1/mint/bolt11`).
  deposit,

  /// Minting a D14 NUT-20 Lightning-address quote (`POST /v1/mint/bolt11`).
  lightningAddressClaim,

  /// Swapping proofs for change/export (`POST /v1/swap`).
  swap,

  /// Locking proofs for an outgoing NIP-61 Nutzap (`POST /v1/swap`).
  nutzapLock,

  /// Redeeming an incoming NIP-61 Nutzap (`POST /v1/swap`).
  nutzapCollect,

  /// Paying a Lightning invoice with NUT-08 change.
  melt;

  /// Serializes enum name for JSON storage.
  String get wireValue => name;

  /// Parses wire name back to [PendingOperationKind].
  static PendingOperationKind parse(String value) =>
      PendingOperationKind.values.firstWhere(
        (v) => v.name == value,
        orElse: () => throw FormatException('Unknown pending op kind: $value'),
      );
}

/// Saved blinded output with its secret and blinding factor so NUT-09
/// `POST /v1/restore` can rebuild the full proof (with DLEQ `r`) after a
/// crash or lost network response.
@immutable
class PendingBlindedOutput extends Equatable {
  /// Creates a [PendingBlindedOutput].
  const PendingBlindedOutput({
    required this.amount,
    required this.keysetId,
    required this.b_,
    required this.secret,
    required this.blindingFactorHex,
    this.isRecipientLocked = false,
  });

  /// Parses [PendingBlindedOutput] from JSON.
  factory PendingBlindedOutput.fromJson(Map<String, dynamic> json) =>
      PendingBlindedOutput(
        amount: json['amount'] as int,
        keysetId: json['id'] as String,
        b_: json['B_'] as String,
        secret: json['secret'] as String,
        blindingFactorHex: json['r'] as String,
        isRecipientLocked: json['locked'] as bool? ?? false,
      );

  /// Denomination in unit.
  final int amount;

  /// Keyset ID used to create this output.
  final String keysetId;

  /// Blinded point `B_` (66-char compressed hex).
  final String b_;

  /// Preimage secret string (random hex or NUT-11 P2PK JSON).
  final String secret;

  /// 64-char hex blinding factor `r`.
  final String blindingFactorHex;

  /// Whether this output is locked to a nutzap recipient (vs change/own).
  final bool isRecipientLocked;

  /// Converts to the wire [BlindedMessage] sent to `POST /v1/restore`.
  BlindedMessage toBlindedMessage() =>
      BlindedMessage(amount: amount, id: keysetId, b_: b_);

  /// Converts back to [BlindedOutput] for unblinding restored signatures.
  BlindedOutput toBlindedOutput() => BlindedOutput(
    message: toBlindedMessage(),
    secret: secret,
    blindingFactorHex: blindingFactorHex,
  );

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'amount': amount,
    'id': keysetId,
    'B_': b_,
    'secret': secret,
    'r': blindingFactorHex,
    if (isRecipientLocked) 'locked': true,
  };

  @override
  List<Object?> get props => [
    amount,
    keysetId,
    b_,
    secret,
    blindingFactorHex,
    isRecipientLocked,
  ];
}

/// Pre-send write-ahead log record for a single mint request that creates
/// ecash, plus optional post-lock nutzap delivery state.
@immutable
class PendingMintOperation extends Equatable {
  /// Creates a [PendingMintOperation].
  const PendingMintOperation({
    required this.id,
    required this.kind,
    required this.mintUrl,
    required this.unit,
    required this.outputs,
    required this.createdAtMs,
    this.inputSecrets = const <String>[],
    this.quoteId,
    this.nutzapEventId,
    this.targetLockKey,
    this.recipientPubkey,
    this.recipientMintRawUrl,
    this.recipientRelays = const <String>[],
    this.videoEventId,
    this.videoAddressableCoord,
    this.videoKind,
    this.comment = '',
    this.amountSats = 0,
    this.minimumChangeSats = 0,
    this.firstEmptyRestoreAtMs,
    this.lockedProofs = const <CashuProof>[],
    this.signedNutzapEventJson,
  });

  /// Parses [PendingMintOperation] from JSON.
  factory PendingMintOperation.fromJson(Map<String, dynamic> json) =>
      PendingMintOperation(
        id: json['id'] as String,
        kind: PendingOperationKind.parse(json['kind'] as String),
        mintUrl: json['mintUrl'] as String,
        unit: json['unit'] as String,
        outputs: (json['outputs'] as List<dynamic>)
            .map(
              (item) =>
                  PendingBlindedOutput.fromJson(item as Map<String, dynamic>),
            )
            .toList(),
        createdAtMs: json['createdAtMs'] as int,
        inputSecrets: (json['inputSecrets'] as List<dynamic>? ?? const [])
            .cast<String>(),
        quoteId: json['quoteId'] as String?,
        nutzapEventId: json['nutzapEventId'] as String?,
        targetLockKey: json['targetLockKey'] as String?,
        recipientPubkey: json['recipientPubkey'] as String?,
        recipientMintRawUrl: json['recipientMintRawUrl'] as String?,
        recipientRelays: (json['recipientRelays'] as List<dynamic>? ?? const [])
            .cast<String>(),
        videoEventId: json['videoEventId'] as String?,
        videoAddressableCoord: json['videoAddressableCoord'] as String?,
        videoKind: json['videoKind'] as int?,
        comment: json['comment'] as String? ?? '',
        amountSats: json['amountSats'] as int? ?? 0,
        minimumChangeSats: json['minimumChangeSats'] as int? ?? 0,
        firstEmptyRestoreAtMs: json['firstEmptyRestoreAtMs'] as int?,
        lockedProofs: (json['lockedProofs'] as List<dynamic>? ?? const [])
            .map((item) => CashuProof.fromJson(item as Map<String, dynamic>))
            .toList(),
        signedNutzapEventJson: json['signedNutzapEventJson'] as String?,
      );

  /// Unique local WAL record ID.
  final String id;

  /// Operation kind.
  final PendingOperationKind kind;

  /// Normalized mint URL.
  final String mintUrl;

  /// Cashu unit (`sat`).
  final String unit;

  /// All outputs sent in this single mint request (recipient + change).
  final List<PendingBlindedOutput> outputs;

  /// Creation timestamp in Unix milliseconds.
  final int createdAtMs;

  /// Input proof secrets spent by this operation (for atomic removal on
  /// restore).
  final List<String> inputSecrets;

  /// Optional mint quote ID (paired with [mintUrl]).
  final String? quoteId;

  /// Optional incoming `9321` event ID being collected.
  final String? nutzapEventId;

  /// Optional target lock key (`ZapTarget.targetLockKey`) for outgoing nutzaps.
  final String? targetLockKey;

  /// Optional nutzap recipient pubkey.
  final String? recipientPubkey;

  /// Verbatim recipient `10019` mint URL echoed in `u` tag.
  final String? recipientMintRawUrl;

  /// Recipient relays for publishing the outgoing `9321`.
  final List<String> recipientRelays;

  /// Optional target video event ID.
  final String? videoEventId;

  /// Optional target video addressable coordinate.
  final String? videoAddressableCoord;

  /// Optional target video kind.
  final int? videoKind;

  /// Optional nutzap comment.
  final String comment;

  /// Intended nutzap/deposit amount in satoshis.
  final int amountSats;

  /// Minimum amount the mint must return after a successful melt.
  final int minimumChangeSats;

  /// Timestamp (ms) when the mint first answered restore with zero signatures
  /// (3-minute late-arrival grace starts here, not at [createdAtMs]).
  final int? firstEmptyRestoreAtMs;

  /// Locked proofs ready to be wrapped into a `9321` event (state 2).
  final List<CashuProof> lockedProofs;

  /// Signed `9321` event JSON awaiting relay acceptance (state 3).
  final String? signedNutzapEventJson;

  /// Returns a copy with updated fields.
  PendingMintOperation copyWith({
    int? firstEmptyRestoreAtMs,
    List<CashuProof>? lockedProofs,
    String? signedNutzapEventJson,
  }) => PendingMintOperation(
    id: id,
    kind: kind,
    mintUrl: mintUrl,
    unit: unit,
    outputs: outputs,
    createdAtMs: createdAtMs,
    inputSecrets: inputSecrets,
    quoteId: quoteId,
    nutzapEventId: nutzapEventId,
    targetLockKey: targetLockKey,
    recipientPubkey: recipientPubkey,
    recipientMintRawUrl: recipientMintRawUrl,
    recipientRelays: recipientRelays,
    videoEventId: videoEventId,
    videoAddressableCoord: videoAddressableCoord,
    videoKind: videoKind,
    comment: comment,
    amountSats: amountSats,
    minimumChangeSats: minimumChangeSats,
    firstEmptyRestoreAtMs: firstEmptyRestoreAtMs ?? this.firstEmptyRestoreAtMs,
    lockedProofs: lockedProofs ?? this.lockedProofs,
    signedNutzapEventJson: signedNutzapEventJson ?? this.signedNutzapEventJson,
  );

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'kind': kind.wireValue,
    'mintUrl': mintUrl,
    'unit': unit,
    'outputs': outputs.map((o) => o.toJson()).toList(),
    'createdAtMs': createdAtMs,
    if (inputSecrets.isNotEmpty) 'inputSecrets': inputSecrets,
    'quoteId': ?quoteId,
    'nutzapEventId': ?nutzapEventId,
    'targetLockKey': ?targetLockKey,
    'recipientPubkey': ?recipientPubkey,
    'recipientMintRawUrl': ?recipientMintRawUrl,
    if (recipientRelays.isNotEmpty) 'recipientRelays': recipientRelays,
    'videoEventId': ?videoEventId,
    'videoAddressableCoord': ?videoAddressableCoord,
    'videoKind': ?videoKind,
    if (comment.isNotEmpty) 'comment': comment,
    if (amountSats > 0) 'amountSats': amountSats,
    if (minimumChangeSats > 0) 'minimumChangeSats': minimumChangeSats,
    'firstEmptyRestoreAtMs': ?firstEmptyRestoreAtMs,
    if (lockedProofs.isNotEmpty)
      'lockedProofs': lockedProofs.map((p) => p.toEventJson()).toList(),
    'signedNutzapEventJson': ?signedNutzapEventJson,
  };

  @override
  List<Object?> get props => [
    id,
    kind,
    mintUrl,
    unit,
    outputs,
    createdAtMs,
    inputSecrets,
    quoteId,
    nutzapEventId,
    targetLockKey,
    recipientPubkey,
    recipientMintRawUrl,
    recipientRelays,
    videoEventId,
    videoAddressableCoord,
    videoKind,
    comment,
    amountSats,
    minimumChangeSats,
    firstEmptyRestoreAtMs,
    lockedProofs,
    signedNutzapEventJson,
  ];
}

/// Cached decrypted NIP-60 `7375` token event keyed by immutable event ID.
@immutable
class CachedTokenEvent extends Equatable {
  /// Creates a [CachedTokenEvent].
  const CachedTokenEvent({
    required this.eventId,
    required this.createdAt,
    required this.mintUrl,
    required this.unit,
    required this.proofs,
    this.deletedEventIds = const <String>[],
  });

  /// Parses [CachedTokenEvent] from JSON.
  factory CachedTokenEvent.fromJson(Map<String, dynamic> json) =>
      CachedTokenEvent(
        eventId: json['eventId'] as String,
        createdAt: json['createdAt'] as int,
        mintUrl: json['mintUrl'] as String,
        unit: json['unit'] as String,
        proofs: (json['proofs'] as List<dynamic>)
            .map((p) => CashuProof.fromJson(p as Map<String, dynamic>))
            .toList(),
        deletedEventIds: (json['del'] as List<dynamic>? ?? const [])
            .cast<String>(),
      );

  /// Immutable Nostr event ID.
  final String eventId;

  /// Event `created_at` Unix seconds.
  final int createdAt;

  /// Normalized mint URL.
  final String mintUrl;

  /// Cashu unit.
  final String unit;

  /// Decrypted proofs in this `7375` event.
  final List<CashuProof> proofs;

  /// Prior `7375` event IDs superseded by this rollover (`del`).
  final List<String> deletedEventIds;

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'eventId': eventId,
    'createdAt': createdAt,
    'mintUrl': mintUrl,
    'unit': unit,
    'proofs': proofs.map((p) => p.toEventJson()).toList(),
    if (deletedEventIds.isNotEmpty) 'del': deletedEventIds,
  };

  @override
  List<Object?> get props => [
    eventId,
    createdAt,
    mintUrl,
    unit,
    proofs,
    deletedEventIds,
  ];
}

/// Locally retained confirmation of a paid Zap.
typedef PaidZap = ({String id, int amountSats});

/// Queued NIP-60 kind `7376` history event waiting for its corresponding
/// `7375` proof backup rollover to settle so `created`/`destroyed` `e` tag
/// references match the committed token events (including across retries).
@immutable
class PendingHistoryEntry extends Equatable {
  /// Creates a [PendingHistoryEntry].
  const PendingHistoryEntry({
    required this.id,
    required this.bucketKey,
    required this.direction,
    required this.amount,
    required this.unit,
    this.mintUrl,
    this.memo,
    this.unencryptedTags = const <List<String>>[],
    this.extraRelays = const <String>[],
  });

  /// Parses [PendingHistoryEntry] from JSON.
  factory PendingHistoryEntry.fromJson(Map<String, dynamic> json) =>
      PendingHistoryEntry(
        id: json['id'] as String,
        bucketKey: json['bucketKey'] as String,
        direction:
            WalletHistoryDirection.parse(json['direction'] as String) ??
            WalletHistoryDirection.outgoing,
        amount: json['amount'] as int,
        unit: json['unit'] as String,
        mintUrl: json['mintUrl'] as String?,
        memo: json['memo'] as String?,
        unencryptedTags: (json['unencryptedTags'] as List<dynamic>? ?? const [])
            .map((tag) => (tag as List<dynamic>).cast<String>())
            .toList(),
        extraRelays: (json['extraRelays'] as List<dynamic>? ?? const [])
            .cast<String>(),
      );

  /// Local deduplication ID.
  final String id;

  /// Bucket key (`<mintUrl>|<unit>`) whose `7375` backup this entry awaits.
  final String bucketKey;

  /// Incoming or outgoing direction.
  final WalletHistoryDirection direction;

  /// Amount in [unit].
  final int amount;

  /// Cashu unit (`sat`).
  final String unit;

  /// Optional mint URL.
  final String? mintUrl;

  /// Optional memo/comment.
  final String? memo;

  /// Unencrypted NIP-60/61 tags (e.g. `redeemed` `e`/`p` tags).
  final List<List<String>> unencryptedTags;

  /// Extra recipient/sender relays for publishing `7376`.
  final List<String> extraRelays;

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'bucketKey': bucketKey,
    'direction': direction.wireValue,
    'amount': amount,
    'unit': unit,
    'mintUrl': ?mintUrl,
    'memo': ?memo,
    if (unencryptedTags.isNotEmpty) 'unencryptedTags': unencryptedTags,
    if (extraRelays.isNotEmpty) 'extraRelays': extraRelays,
  };

  @override
  List<Object?> get props => [
    id,
    bucketKey,
    direction,
    amount,
    unit,
    mintUrl,
    memo,
    unencryptedTags,
    extraRelays,
  ];
}

/// Complete persisted per-account local wallet state and WAL.
@immutable
class WalletLocalState extends Equatable {
  /// Creates a [WalletLocalState].
  const WalletLocalState({
    required this.accountPubkey,
    this.walletPrivkeyHex,
    this.retiredPrivkeysHex = const <String>[],
    this.mints = const <String>[],
    this.proofsByBucket = const <String, List<CashuProof>>{},
    this.liveTokenEventIds = const <String, List<String>>{},
    this.pendingProofBackups = const <String>{},
    this.pendingHistoryEntries = const <PendingHistoryEntry>[],
    this.localWalletEventJson,
    this.localNutzapInfoEventJson,
    this.nutzapRetractionAt,
    this.decryptedTokenCache = const <String, CachedTokenEvent>{},
    this.pendingOperations = const <PendingMintOperation>[],
    this.processedNutzapIds = const <String>{},
    this.unredeemableNutzapIds = const <String>{},
    this.activeDepositQuotes = const <DepositQuote>[],
    this.pendingExportedToken,
    this.unacknowledgedZaps = const <String, PaidZap>{},
    this.lightningAddress,
    this.signerDeclinedAutoInit = false,
  });

  /// Creates an empty initial state for [accountPubkey].
  factory WalletLocalState.empty(String accountPubkey) =>
      WalletLocalState(accountPubkey: accountPubkey.toLowerCase());

  /// Parses [WalletLocalState] from JSON string.
  factory WalletLocalState.fromJsonString(String raw) =>
      WalletLocalState.fromJson(jsonDecode(raw) as Map<String, dynamic>);

  /// Parses [WalletLocalState] from JSON map.
  factory WalletLocalState.fromJson(Map<String, dynamic> json) {
    final rawBuckets =
        json['proofsByBucket'] as Map<String, dynamic>? ?? const {};
    final proofsByBucket = <String, List<CashuProof>>{
      for (final entry in rawBuckets.entries)
        entry.key: (entry.value as List<dynamic>)
            .map((p) => CashuProof.fromJson(p as Map<String, dynamic>))
            .toList(),
    };
    final rawLive =
        json['liveTokenEventIds'] as Map<String, dynamic>? ?? const {};
    final liveTokenEventIds = <String, List<String>>{
      for (final entry in rawLive.entries)
        entry.key: (entry.value as List<dynamic>).cast<String>(),
    };
    final rawCache =
        json['decryptedTokenCache'] as Map<String, dynamic>? ?? const {};
    final decryptedTokenCache = <String, CachedTokenEvent>{
      for (final entry in rawCache.entries)
        entry.key: CachedTokenEvent.fromJson(
          entry.value as Map<String, dynamic>,
        ),
    };
    final rawQuotes = json['activeDepositQuotes'] as List<dynamic>? ?? const [];
    final activeDepositQuotes = rawQuotes.map((q) {
      final map = q as Map<String, dynamic>;
      return DepositQuote(
        mintUrl: map['mintUrl'] as String,
        quoteId: map['quoteId'] as String,
        bolt11: map['bolt11'] as String,
        amountSats: map['amountSats'] as int,
        unit: map['unit'] as String,
        expiresAt: map['expiresAt'] as int?,
      );
    }).toList();

    return WalletLocalState(
      accountPubkey: (json['accountPubkey'] as String).toLowerCase(),
      walletPrivkeyHex: json['walletPrivkeyHex'] as String?,
      retiredPrivkeysHex:
          (json['retiredPrivkeysHex'] as List<dynamic>? ?? const [])
              .cast<String>(),
      mints: (json['mints'] as List<dynamic>? ?? const []).cast<String>(),
      proofsByBucket: proofsByBucket,
      liveTokenEventIds: liveTokenEventIds,
      pendingProofBackups:
          (json['pendingProofBackups'] as List<dynamic>? ?? const [])
              .cast<String>()
              .toSet(),
      pendingHistoryEntries:
          (json['pendingHistoryEntries'] as List<dynamic>? ?? const [])
              .map(
                (item) =>
                    PendingHistoryEntry.fromJson(item as Map<String, dynamic>),
              )
              .toList(),
      localWalletEventJson: json['localWalletEventJson'] as String?,
      localNutzapInfoEventJson: json['localNutzapInfoEventJson'] as String?,
      nutzapRetractionAt: json['nutzapRetractionAt'] as int?,
      decryptedTokenCache: decryptedTokenCache,
      pendingOperations:
          (json['pendingOperations'] as List<dynamic>? ?? const [])
              .map(
                (item) =>
                    PendingMintOperation.fromJson(item as Map<String, dynamic>),
              )
              .toList(),
      processedNutzapIds:
          (json['processedNutzapIds'] as List<dynamic>? ?? const [])
              .cast<String>()
              .toSet(),
      unredeemableNutzapIds:
          (json['unredeemableNutzapIds'] as List<dynamic>? ?? const [])
              .cast<String>()
              .toSet(),
      activeDepositQuotes: activeDepositQuotes,
      pendingExportedToken: json['pendingExportedToken'] as String?,
      unacknowledgedZaps: <String, PaidZap>{
        for (final entry
            in (json['unacknowledgedZaps'] as Map<String, dynamic>? ?? const {})
                .entries)
          entry.key: (
            id: (entry.value as Map<String, dynamic>)['id'] as String,
            amountSats:
                (entry.value as Map<String, dynamic>)['amountSats'] as int,
          ),
      },
      lightningAddress: json['lightningAddress'] as String?,
      signerDeclinedAutoInit: json['signerDeclinedAutoInit'] as bool? ?? false,
    );
  }

  /// Canonical storage bucket key for `(mintUrl, unit)`.
  static String bucketKey(String mintUrl, String unit) =>
      '${normalizeMintUrl(mintUrl)}|${unit.toLowerCase()}';

  /// Owning Nostr account 64-char hex pubkey.
  final String accountPubkey;

  /// Active NIP-60 wallet P2PK private key (64-char hex).
  final String? walletPrivkeyHex;

  /// Retired P2PK private keys retained from first-login races so incoming
  /// nutzaps and NUT-20 quotes locked to them remain claimable.
  final List<String> retiredPrivkeysHex;

  /// Configured normalized mint URLs.
  final List<String> mints;

  /// Spendable proofs keyed by `bucketKey(mintUrl, unit)`.
  final Map<String, List<CashuProof>> proofsByBucket;

  /// Active relay `7375` event IDs keyed by `bucketKey(mintUrl, unit)`.
  final Map<String, List<String>> liveTokenEventIds;

  /// Mint and unit buckets whose latest proofs still need relay backup.
  final Set<String> pendingProofBackups;

  /// NIP-60 `7376` history entries queued until their bucket's `7375` proof
  /// backup settles with concrete `created`/`destroyed` event IDs.
  final List<PendingHistoryEntry> pendingHistoryEntries;

  /// Local signed `17375` event JSON saved before publishing (survives relay
  /// write-to-read visibility lag).
  final String? localWalletEventJson;

  /// Spendable proofs grouped by mint and unit, with duplicate proofs removed.
  List<WalletUnitBalance> get balances {
    final balances = <WalletUnitBalance>[];
    for (final entry in proofsByBucket.entries) {
      final parts = entry.key.split('|');
      if (parts.length != 2) continue;
      final deduped = deduplicateProofsBySecret(entry.value);
      final total = deduped.fold<int>(0, (sum, p) => sum + p.amount);
      if (total > 0) {
        balances.add(
          WalletUnitBalance(
            mintUrl: parts[0],
            unit: parts[1],
            amount: total,
            proofCount: deduped.length,
          ),
        );
      }
    }
    return List<WalletUnitBalance>.unmodifiable(balances);
  }

  /// Local signed `10019` event JSON saved before publishing.
  final String? localNutzapInfoEventJson;

  /// New advertisements must be newer than this NIP-09 deletion timestamp.
  final int? nutzapRetractionAt;

  /// Decrypt-once cache of immutable `7375` events keyed by event ID.
  final Map<String, CachedTokenEvent> decryptedTokenCache;

  /// Pre-send WAL records awaiting settlement/recovery.
  final List<PendingMintOperation> pendingOperations;

  /// Incoming `9321` event IDs already redeemed.
  final Set<String> processedNutzapIds;

  /// Incoming `9321` event IDs permanently refused by mint (do not retry).
  final Set<String> unredeemableNutzapIds;

  /// Pending user-initiated deposit quotes.
  final List<DepositQuote> activeDepositQuotes;

  /// Encoded bearer token retained until the mint confirms redemption.
  final String? pendingExportedToken;

  /// Paid Zaps awaiting acknowledgement, keyed by [ZapTarget.targetLockKey].
  final Map<String, PaidZap> unacknowledgedZaps;

  /// Last known `name@divine.video` Lightning address, if any.
  final String? lightningAddress;

  /// Whether a prompting signer declined auto-init (D3a).
  final bool signerDeclinedAutoInit;

  /// All private keys held by this device (active first, then retired).
  List<String> get allClaimPrivkeys => <String>[
    ?walletPrivkeyHex,
    ...retiredPrivkeysHex,
  ];

  /// Returns a copy with updated fields.
  WalletLocalState copyWith({
    String? walletPrivkeyHex,
    List<String>? retiredPrivkeysHex,
    List<String>? mints,
    Map<String, List<CashuProof>>? proofsByBucket,
    Map<String, List<String>>? liveTokenEventIds,
    Set<String>? pendingProofBackups,
    List<PendingHistoryEntry>? pendingHistoryEntries,
    String? localWalletEventJson,
    String? localNutzapInfoEventJson,
    bool clearLocalNutzapInfo = false,
    int? nutzapRetractionAt,
    bool clearNutzapRetraction = false,
    Map<String, CachedTokenEvent>? decryptedTokenCache,
    List<PendingMintOperation>? pendingOperations,
    Set<String>? processedNutzapIds,
    Set<String>? unredeemableNutzapIds,
    List<DepositQuote>? activeDepositQuotes,
    String? pendingExportedToken,
    bool clearPendingExport = false,
    Map<String, PaidZap>? unacknowledgedZaps,
    String? lightningAddress,
    bool clearLightningAddress = false,
    bool? signerDeclinedAutoInit,
  }) => WalletLocalState(
    accountPubkey: accountPubkey,
    walletPrivkeyHex: walletPrivkeyHex ?? this.walletPrivkeyHex,
    retiredPrivkeysHex: retiredPrivkeysHex ?? this.retiredPrivkeysHex,
    mints: mints ?? this.mints,
    proofsByBucket: proofsByBucket ?? this.proofsByBucket,
    liveTokenEventIds: liveTokenEventIds ?? this.liveTokenEventIds,
    pendingProofBackups: pendingProofBackups ?? this.pendingProofBackups,
    pendingHistoryEntries: pendingHistoryEntries ?? this.pendingHistoryEntries,
    localWalletEventJson: localWalletEventJson ?? this.localWalletEventJson,
    localNutzapInfoEventJson: clearLocalNutzapInfo
        ? null
        : (localNutzapInfoEventJson ?? this.localNutzapInfoEventJson),
    nutzapRetractionAt: clearNutzapRetraction
        ? null
        : nutzapRetractionAt ?? this.nutzapRetractionAt,
    decryptedTokenCache: decryptedTokenCache ?? this.decryptedTokenCache,
    pendingOperations: pendingOperations ?? this.pendingOperations,
    processedNutzapIds: processedNutzapIds ?? this.processedNutzapIds,
    unredeemableNutzapIds: unredeemableNutzapIds ?? this.unredeemableNutzapIds,
    activeDepositQuotes: activeDepositQuotes ?? this.activeDepositQuotes,
    pendingExportedToken: clearPendingExport
        ? null
        : pendingExportedToken ?? this.pendingExportedToken,
    unacknowledgedZaps: unacknowledgedZaps ?? this.unacknowledgedZaps,
    lightningAddress: clearLightningAddress
        ? null
        : (lightningAddress ?? this.lightningAddress),
    signerDeclinedAutoInit:
        signerDeclinedAutoInit ?? this.signerDeclinedAutoInit,
  );

  /// Serializes to JSON map.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'accountPubkey': accountPubkey,
    'walletPrivkeyHex': ?walletPrivkeyHex,
    if (retiredPrivkeysHex.isNotEmpty) 'retiredPrivkeysHex': retiredPrivkeysHex,
    if (mints.isNotEmpty) 'mints': mints,
    if (proofsByBucket.isNotEmpty)
      'proofsByBucket': <String, dynamic>{
        for (final entry in proofsByBucket.entries)
          entry.key: entry.value.map((p) => p.toEventJson()).toList(),
      },
    if (liveTokenEventIds.isNotEmpty) 'liveTokenEventIds': liveTokenEventIds,
    if (pendingProofBackups.isNotEmpty)
      'pendingProofBackups': pendingProofBackups.toList(),
    if (pendingHistoryEntries.isNotEmpty)
      'pendingHistoryEntries': pendingHistoryEntries
          .map((e) => e.toJson())
          .toList(),
    'localWalletEventJson': ?localWalletEventJson,
    'localNutzapInfoEventJson': ?localNutzapInfoEventJson,
    'nutzapRetractionAt': ?nutzapRetractionAt,
    if (decryptedTokenCache.isNotEmpty)
      'decryptedTokenCache': <String, dynamic>{
        for (final entry in decryptedTokenCache.entries)
          entry.key: entry.value.toJson(),
      },
    if (pendingOperations.isNotEmpty)
      'pendingOperations': pendingOperations.map((o) => o.toJson()).toList(),
    if (processedNutzapIds.isNotEmpty)
      'processedNutzapIds': processedNutzapIds.toList(),
    if (unredeemableNutzapIds.isNotEmpty)
      'unredeemableNutzapIds': unredeemableNutzapIds.toList(),
    if (activeDepositQuotes.isNotEmpty)
      'activeDepositQuotes': activeDepositQuotes
          .map(
            (q) => <String, dynamic>{
              'mintUrl': q.mintUrl,
              'quoteId': q.quoteId,
              'bolt11': q.bolt11,
              'amountSats': q.amountSats,
              'unit': q.unit,
              'expiresAt': ?q.expiresAt,
            },
          )
          .toList(),
    'lightningAddress': ?lightningAddress,
    'pendingExportedToken': ?pendingExportedToken,
    if (unacknowledgedZaps.isNotEmpty)
      'unacknowledgedZaps': {
        for (final entry in unacknowledgedZaps.entries)
          entry.key: {
            'id': entry.value.id,
            'amountSats': entry.value.amountSats,
          },
      },
    if (signerDeclinedAutoInit) 'signerDeclinedAutoInit': true,
  };

  /// Serializes to JSON string.
  String toJsonString() => jsonEncode(toJson());

  @override
  List<Object?> get props => [
    accountPubkey,
    walletPrivkeyHex,
    retiredPrivkeysHex,
    mints,
    proofsByBucket,
    liveTokenEventIds,
    pendingProofBackups,
    pendingHistoryEntries,
    localWalletEventJson,
    localNutzapInfoEventJson,
    nutzapRetractionAt,
    decryptedTokenCache,
    pendingOperations,
    processedNutzapIds,
    unredeemableNutzapIds,
    activeDepositQuotes,
    pendingExportedToken,
    unacknowledgedZaps,
    lightningAddress,
    signerDeclinedAutoInit,
  ];
}

/// Abstract atomic per-account persistence for [WalletLocalState].
///
/// App layer backs this with an encrypted atomic-write file outside
/// `db_client` so iOS/macOS builds never gain Drift schema churn.
abstract class WalletLocalStore {
  /// Loads the persisted state for [accountPubkey], or `null` if absent.
  Future<WalletLocalState?> read(String accountPubkey);

  /// Atomically persists [state] for its `accountPubkey`.
  Future<void> write(WalletLocalState state);

  /// Permanently removes persisted local state for [accountPubkey] on logout
  /// or account deletion.
  Future<void> delete(String accountPubkey);
}

/// Pure-Dart in-memory [WalletLocalStore] for tests and ephemeral sessions.
class InMemoryWalletLocalStore implements WalletLocalStore {
  final Map<String, String> _blobs = <String, String>{};

  @override
  Future<WalletLocalState?> read(String accountPubkey) async {
    final raw = _blobs[accountPubkey.toLowerCase()];
    if (raw == null) return null;
    return WalletLocalState.fromJsonString(raw);
  }

  @override
  Future<void> write(WalletLocalState state) async {
    _blobs[state.accountPubkey.toLowerCase()] = state.toJsonString();
  }

  @override
  Future<void> delete(String accountPubkey) async {
    _blobs.remove(accountPubkey.toLowerCase());
  }
}
