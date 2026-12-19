// ABOUTME: Pure-Dart Cashu NIP-60/61/57/D14 WalletRepository implementation.
// ABOUTME: Enforces readCurrentVersion, NUT-09 WAL recovery, and D7-D14 rules.

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:bip340/bip340.dart' as bip340;
import 'package:cashu_client/cashu_client.dart';
import 'package:http/http.dart' as http;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:wallet_repository/src/models/wallet_models.dart';
import 'package:wallet_repository/src/protocols/lightning_address_client.dart';
import 'package:wallet_repository/src/protocols/lnurl_zap_client.dart';
import 'package:wallet_repository/src/protocols/nip60_codec.dart';
import 'package:wallet_repository/src/protocols/proof_selection.dart';
import 'package:wallet_repository/src/storage/wallet_local_store.dart';
import 'package:wallet_repository/src/wallet_repository.dart';

/// Factory creating a [CashuMintClient] for a normalized mint URL.
typedef CashuMintClientFactory = CashuMintClient Function(String mintUrl);

/// Configuration options for [CashuWalletRepository].
class CashuWalletConfig {
  /// Creates a [CashuWalletConfig].
  const CashuWalletConfig({
    this.defaultMintUrl,
    this.primaryRelayUrl = 'wss://relay.divine.video',
    this.lightningAddressApiBaseUrl,
    this.nutzapsEnabled = false,
    this.allowInsecureLocalhost = false,
    this.emptyRestoreGrace = const Duration(minutes: 3),
    this.unpaidQuoteExpiryGrace = const Duration(hours: 1),
    this.unsettledTargetBlockWindow = const Duration(hours: 1),
    this.maxUnreachableFailuresPerMint = 2,
  });

  /// Optional single preset default mint URL
  /// (D1: `https://mint.minibits.cash/Bitcoin`).
  final String? defaultMintUrl;

  /// Primary Divine relay URL.
  final String primaryRelayUrl;

  /// Optional D14 Lightning-address API base URL (`https://names.divine.video`).
  final String? lightningAddressApiBaseUrl;

  /// Gates `10019` publish and `9321` sending until D8 relay support is live.
  final bool nutzapsEnabled;

  /// Allows `http://localhost` / `http://127.0.0.1` in local test builds only.
  final bool allowInsecureLocalhost;

  /// Grace window after the mint's first empty NUT-09 restore answer before
  /// dropping or retrying an unsettled request.
  final Duration emptyRestoreGrace;

  /// Grace window past `max(server.expires_at, mint.expiry)` before reporting
  /// an `UNPAID` Lightning-address quote as dead, and past the mint's expiry
  /// before dropping an unpaid deposit invoice.
  final Duration unpaidQuoteExpiryGrace;

  /// Upper bound for holding a zap target blocked on an unreachable mint.
  final Duration unsettledTargetBlockWindow;

  /// Per-pass cap on unreachable failures per mint.
  final int maxUnreachableFailuresPerMint;
}

/// Pure-Dart implementation of [WalletRepository] backing Cashu ecash,
/// NIP-60 cloud backup, NIP-61 Nutzaps, NIP-57 Lightning Zap melt fallback,
/// and D14 NUT-20 Lightning-address collection.
class CashuWalletRepository implements WalletRepository {
  /// Creates a [CashuWalletRepository].
  CashuWalletRepository({
    required String accountPubkey,
    required NostrSigner signer,
    required NostrClient nostrClient,
    required WalletLocalStore localStore,
    CashuWalletConfig config = const CashuWalletConfig(),
    CashuMintClientFactory? mintClientFactory,
    LnurlZapClient? lnurlClient,
    LightningAddressClient? lightningAddressClient,
    http.Client? httpClient,
    DateTime Function()? clock,
    bool Function()? isSessionActive,
    bool Function()? canSendZaps,
    Future<Event?> Function(Event)? signRetractionEvent,
    int? Function()? readPendingNutzapRetractionAt,
    void Function(int? createdAt)? writePendingNutzapRetractionAt,
    bool Function(String senderPubkey)? isSenderBlocked,
    Future<void>? previousSessionClosed,
  }) : _accountPubkey = accountPubkey.toLowerCase(),
       _signer = signer,
       _nostrClient = nostrClient,
       _localStore = localStore,
       _config = config,
       _mintClientFactory =
           mintClientFactory ??
           ((url) => CashuMintClient(
             url,
             httpClient: httpClient,
             allowInsecureLocalhost: config.allowInsecureLocalhost,
           )),
       _lnurlClient =
           lnurlClient ??
           LnurlZapClient(
             httpClient: httpClient,
             allowInsecureLocalhost: config.allowInsecureLocalhost,
           ),
       _ownsLnurlClient = lnurlClient == null,
       _lightningAddressClient =
           lightningAddressClient ??
           (config.lightningAddressApiBaseUrl != null &&
                   config.lightningAddressApiBaseUrl!.isNotEmpty
               ? LightningAddressClient(
                   baseUrl: config.lightningAddressApiBaseUrl!,
                   signer: signer,
                   expectedAccountPubkey: accountPubkey,
                   httpClient: httpClient,
                   allowInsecureLocalhost: config.allowInsecureLocalhost,
                 )
               : null),
       _ownsLightningAddressClient =
           lightningAddressClient == null &&
           config.lightningAddressApiBaseUrl != null &&
           config.lightningAddressApiBaseUrl!.isNotEmpty,
       _clock = clock ?? DateTime.now,
       _isSessionActive = isSessionActive,
       _canSendZaps = canSendZaps,
       _signRetractionEvent = signRetractionEvent,
       _readPendingNutzapRetractionAt = readPendingNutzapRetractionAt,
       _writePendingNutzapRetractionAt = writePendingNutzapRetractionAt,
       _isSenderBlocked = isSenderBlocked,
       _queue = previousSessionClosed ?? Future<void>.value();

  final String _accountPubkey;
  final NostrSigner _signer;
  final NostrClient _nostrClient;
  final WalletLocalStore _localStore;
  final CashuWalletConfig _config;
  final CashuMintClientFactory _mintClientFactory;
  final LnurlZapClient _lnurlClient;
  final bool _ownsLnurlClient;
  final LightningAddressClient? _lightningAddressClient;
  final bool _ownsLightningAddressClient;
  final DateTime Function() _clock;
  final bool Function()? _isSessionActive;
  int? _lastNutzapRetractionAt;
  final bool Function()? _canSendZaps;
  final Future<Event?> Function(Event)? _signRetractionEvent;
  final int? Function()? _readPendingNutzapRetractionAt;
  final void Function(int? createdAt)? _writePendingNutzapRetractionAt;
  final bool Function(String senderPubkey)? _isSenderBlocked;

  int? get _pendingNutzapRetractionAt {
    final external = _readPendingNutzapRetractionAt?.call();
    if (external == null) return _lastNutzapRetractionAt;
    if (_lastNutzapRetractionAt == null) return external;
    return math.max(_lastNutzapRetractionAt!, external);
  }

  void _recordPendingNutzapRetractionAt(int createdAt) {
    final next = math.max(_pendingNutzapRetractionAt ?? 0, createdAt);
    _lastNutzapRetractionAt = next;
    _writePendingNutzapRetractionAt?.call(next);
  }

  void _clearPendingNutzapRetractionAt(int publishedCreatedAt) {
    _lastNutzapRetractionAt = null;
    final external = _readPendingNutzapRetractionAt?.call();
    if (external != null && external < publishedCreatedAt) {
      _writePendingNutzapRetractionAt?.call(null);
    }
  }

  static const int _maxTrackedUnredeemableNutzapIds = 2000;

  final Map<String, CashuMintClient> _mintClients = <String, CashuMintClient>{};
  final Map<String, Map<String, CashuKeysetKeys>> _keysetKeysCache =
      <String, Map<String, CashuKeysetKeys>>{};
  final Map<String, Map<String, int>> _keysetFeeCache =
      <String, Map<String, int>>{};
  final StreamController<WalletSnapshot> _snapshotController =
      StreamController<WalletSnapshot>.broadcast();

  WalletLocalState? _state;
  WalletSnapshot _currentSnapshot = const WalletSnapshot(
    isEnabled: true,
    isInitialized: false,
  );
  Future<void> _queue;
  bool _disposed = false;
  int _recoveryOffset = 0;

  @override
  bool get isEnabled => !_disposed && (_isSessionActive?.call() ?? true);

  @override
  Stream<WalletSnapshot> get snapshotStream => _snapshotController.stream;

  @override
  WalletSnapshot get currentSnapshot => _currentSnapshot;

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        _requireActiveSession();
        completer.complete(await action());
      } on Object catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  void _requireActiveSession() {
    if (!isEnabled) throw StateError('Wallet session ended');
  }

  Future<Event?> _signWalletEvent(
    Event event, {
    Future<Event?> Function(Event)? sign,
  }) async {
    if (!isEnabled) return null;
    final expectedId = event.id;
    final signed = await (sign ?? _signer.signEvent)(event);
    if (!isEnabled ||
        signed == null ||
        signed.pubkey != _accountPubkey ||
        signed.id != expectedId ||
        !signed.isValid ||
        !signed.isSigned) {
      return null;
    }
    return signed;
  }

  Future<PublishOutcome> _publishWalletEvent(
    Event event, {
    List<String>? targetRelays,
    bool Function()? canPublish,
  }) => _nostrClient.publishEventAwaitOk(
    event,
    targetRelays: targetRelays,
    canPublish: canPublish ?? () => isEnabled,
  );

  Future<WalletLocalState> _loadState() async {
    if (_state != null) return _state!;
    final loaded =
        await _localStore.read(_accountPubkey) ??
        WalletLocalState.empty(_accountPubkey);
    _state = loaded;
    _emitSnapshot(loaded);
    return loaded;
  }

  Future<void> _saveState(WalletLocalState next) async {
    await _localStore.write(next);
    _state = next;
    _emitSnapshot(next);
  }

  void _emitSnapshot(WalletLocalState state) {
    final privkey = state.walletPrivkeyHex;
    final xOnly = privkey != null && privkey.length == 64
        ? bip340.getPublicKey(privkey).toLowerCase()
        : null;
    final snapshot = WalletSnapshot(
      isEnabled: true,
      isInitialized: privkey != null,
      walletPubkeyXOnly: xOnly,
      mints: List<String>.unmodifiable(state.mints),
      balances: state.balances,
      lightningAddress: state.lightningAddress,
      unsettledOperationCount: state.pendingOperations.length,
      nutzapsEnabled: _config.nutzapsEnabled,
    );
    _currentSnapshot = snapshot;
    if (!_disposed && !_snapshotController.isClosed) {
      _snapshotController.add(snapshot);
    }
  }

  CashuMintClient _mintClientFor(String mintUrl) {
    final normalized = normalizeMintUrl(
      mintUrl,
      allowInsecureLocalhost: _config.allowInsecureLocalhost,
    );
    return _mintClients.putIfAbsent(
      normalized,
      () => _mintClientFactory(normalized),
    );
  }

  /// Checks whether the signer supports NIP-44 via an actual round-trip probe
  /// (Decision D6). Distinguishes refusal ([SignerRequestRefusedException])
  /// from unavailability (`null` return).
  Future<({bool available, bool refused})> _probeNip44() async {
    try {
      final encrypted = await _signer.nip44Encrypt(_accountPubkey, 'divine');
      if (encrypted == null || encrypted.isEmpty) {
        return (available: false, refused: false);
      }
      final decrypted = await _signer.nip44Decrypt(_accountPubkey, encrypted);
      if (decrypted != 'divine') {
        return (available: false, refused: false);
      }
      return (available: true, refused: false);
    } on SignerRequestRefusedException {
      return (available: false, refused: true);
    } on Object {
      return (available: false, refused: false);
    }
  }

  @override
  Future<WalletInitResult> ensureInitialized({
    bool userInitiated = false,
  }) => _enqueue(() async {
    var state = await _loadState();
    if (!userInitiated &&
        state.signerDeclinedAutoInit &&
        state.walletPrivkeyHex == null) {
      return WalletInitResult(
        status: WalletInitStatus.signerRefused,
        snapshot: _currentSnapshot,
      );
    }

    // Read the account's NIP-65 relay list first so Keycast/imported keys
    // discover any existing wallet hosted on external relays before creating.
    final extraRelays = await _readAccountNip65Relays();

    // Settled read of kind 17375 via readCurrentVersion (satisfies AST guard).
    final walletRead = await _nostrClient.readCurrentVersion(
      kind: WalletKind.walletMetadata,
      pubkey: _accountPubkey,
      extraRelays: extraRelays,
    );

    final localWalletEvent = _tryParseEventJson(state.localWalletEventJson);

    if (walletRead is CurrentVersionFailed && localWalletEvent == null) {
      return WalletInitResult(
        status: WalletInitStatus.relayReadFailed,
        snapshot: _currentSnapshot,
        errorMessage: 'Could not verify whether a wallet already exists',
      );
    }

    final winningEvent = switch (walletRead) {
      CurrentVersionFound(:final event) =>
        localWalletEvent == null
            ? event
            : pickNewerReplaceableEvent(event, localWalletEvent),
      CurrentVersionAbsent() => localWalletEvent,
      CurrentVersionFailed() => localWalletEvent,
    };

    if (winningEvent != null) {
      final String? plaintext;
      try {
        plaintext = await _signer.nip44Decrypt(
          _accountPubkey,
          winningEvent.content,
        );
      } on SignerRequestRefusedException {
        if (!userInitiated) {
          state = state.copyWith(signerDeclinedAutoInit: true);
          await _saveState(state);
        }
        return WalletInitResult(
          status: WalletInitStatus.signerRefused,
          snapshot: _currentSnapshot,
        );
      } on Object {
        // Un-decryptable existing 17375 MUST be treated as existing — never
        // overwrite it!
        return WalletInitResult(
          status: WalletInitStatus.undecryptableExistingWallet,
          snapshot: _currentSnapshot,
          errorMessage: 'Existing wallet metadata could not be decrypted',
        );
      }
      if (plaintext == null || plaintext.isEmpty) {
        return WalletInitResult(
          status: WalletInitStatus.undecryptableExistingWallet,
          snapshot: _currentSnapshot,
          errorMessage: 'Existing wallet metadata could not be decrypted',
        );
      }

      final WalletMetadataPayload payload;
      try {
        payload = decodeWalletMetadataPlaintext(
          plaintext,
          allowInsecureLocalhost: _config.allowInsecureLocalhost,
        );
      } on FormatException {
        return WalletInitResult(
          status: WalletInitStatus.undecryptableExistingWallet,
          snapshot: _currentSnapshot,
          errorMessage: 'Existing wallet metadata is malformed',
        );
      }

      state = _adoptWalletMetadata(state, winningEvent, payload);
      await _saveState(state);

      // Re-broadcast our saved local event unchanged if relay had none/older
      // (survives relay ~150-180s write-to-read lag without re-signing).
      if (walletRead is CurrentVersionAbsent ||
          (walletRead is CurrentVersionFound &&
              walletRead.event.id != winningEvent.id)) {
        await _publishWalletEvent(winningEvent);
      }

      if (_config.nutzapsEnabled) {
        await _ensureNutzapInfoSynced(state);
      }
      return WalletInitResult(
        status: WalletInitStatus.adopted,
        snapshot: _currentSnapshot,
      );
    }

    // No wallet exists on any relay or locally — probe NIP-44 first.
    final probe = await _probeNip44();
    if (probe.refused) {
      if (!userInitiated) {
        state = state.copyWith(signerDeclinedAutoInit: true);
        await _saveState(state);
      }
      return WalletInitResult(
        status: WalletInitStatus.signerRefused,
        snapshot: _currentSnapshot,
      );
    }
    if (!probe.available) {
      return WalletInitResult(
        status: WalletInitStatus.signerUnavailable,
        snapshot: _currentSnapshot,
      );
    }

    final initialMints = <String>[];
    if (_config.defaultMintUrl != null &&
        _config.defaultMintUrl!.trim().isNotEmpty) {
      initialMints.add(
        normalizeMintUrl(
          _config.defaultMintUrl!,
          allowInsecureLocalhost: _config.allowInsecureLocalhost,
        ),
      );
    }
    if (initialMints.isEmpty && !userInitiated) {
      return WalletInitResult(
        status: WalletInitStatus.noMintConfigured,
        snapshot: _currentSnapshot,
      );
    }

    // D9: generate a fresh wallet private key normalized to even-Y form.
    final privkey = generateEvenYPrivateKey();
    final metadataJson = encodeWalletMetadataPlaintext(
      WalletMetadataPayload(privkeyHex: privkey, mints: initialMints),
    );
    final String? encrypted;
    try {
      encrypted = await _signer.nip44Encrypt(_accountPubkey, metadataJson);
    } on SignerRequestRefusedException {
      if (!userInitiated) {
        state = state.copyWith(signerDeclinedAutoInit: true);
        await _saveState(state);
      }
      return WalletInitResult(
        status: WalletInitStatus.signerRefused,
        snapshot: _currentSnapshot,
      );
    }
    if (encrypted == null) {
      return WalletInitResult(
        status: WalletInitStatus.signerUnavailable,
        snapshot: _currentSnapshot,
      );
    }

    final unsigned = Event(
      _accountPubkey,
      WalletKind.walletMetadata,
      const <List<String>>[],
      encrypted,
    );
    final Event? signed;
    try {
      signed = await _signWalletEvent(unsigned);
    } on SignerRequestRefusedException {
      if (!userInitiated) {
        state = state.copyWith(signerDeclinedAutoInit: true);
        await _saveState(state);
      }
      return WalletInitResult(
        status: WalletInitStatus.signerRefused,
        snapshot: _currentSnapshot,
      );
    }
    if (signed == null) {
      return WalletInitResult(
        status: WalletInitStatus.signerUnavailable,
        snapshot: _currentSnapshot,
      );
    }

    // Save locally BEFORE publishing so a reload inside the relay's write-to-
    // read lag window reuses this exact signed event instead of creating a
    // second key.
    state = state.copyWith(
      walletPrivkeyHex: privkey,
      mints: initialMints,
      localWalletEventJson: jsonEncode(signed.toJson()),
      signerDeclinedAutoInit: false,
    );
    await _saveState(state);

    await _publishWalletEvent(signed);

    if (_config.nutzapsEnabled) {
      await _ensureNutzapInfoSynced(state);
    }
    return WalletInitResult(
      status: WalletInitStatus.created,
      snapshot: _currentSnapshot,
    );
  });

  Future<List<String>> _readAccountNip65Relays() async {
    final read = await _nostrClient.readCurrentVersion(
      kind: WalletKind.relayList,
      pubkey: _accountPubkey,
    );
    if (read is! CurrentVersionFound) return const <String>[];
    final parsed = parseNip65Relays(read.event);
    return <String>{...parsed.readRelays, ...parsed.writeRelays}.toList();
  }

  /// Verifies kind `10019` matches the active wallet pubkey and includes our
  /// NUT-09-capable mints without clobbering other devices' valid mints.
  Future<void> _ensureNutzapInfoSynced(WalletLocalState state) async {
    final privkey = state.walletPrivkeyHex;
    if (privkey == null) return;
    final expectedXOnly = bip340.getPublicKey(privkey).toLowerCase();

    final read = await _nostrClient.readCurrentVersion(
      kind: WalletKind.nutzapInfo,
      pubkey: _accountPubkey,
    );
    if (read is CurrentVersionFailed) return;

    final local10019 = _tryParseEventJson(state.localNutzapInfoEventJson);
    final winning10019 = switch (read) {
      CurrentVersionFound(:final event) =>
        local10019 == null
            ? event
            : pickNewerReplaceableEvent(event, local10019),
      CurrentVersionAbsent() => local10019,
      CurrentVersionFailed() => null,
    };

    // Advertise mints that can enforce locks, verify proofs, and restore them.
    final usableLocalMints = <String>[];
    for (final mint in state.mints) {
      if (await _mintSupports(mint, const [9, 11, 12])) {
        usableLocalMints.add(mint);
      }
    }
    if (usableLocalMints.isEmpty) return;

    final existingInfo = winning10019 == null
        ? null
        : parseNutzapReceiveInfo(
            winning10019,
            allowInsecureLocalhost: _config.allowInsecureLocalhost,
          );
    final mergedMints = <String>{
      if (existingInfo != null)
        ...existingInfo.mints.map((m) => m.normalizedUrl),
      ...usableLocalMints,
    }.toList();
    final mergedRelays = <String>{
      _config.primaryRelayUrl,
      if (existingInfo != null) ...existingInfo.relays,
    }.toList();

    final retractionAt = state.nutzapRetractionAt;
    final pendingRetractionAt = _pendingNutzapRetractionAt;
    final hasRetraction = retractionAt != null || pendingRetractionAt != null;
    final needsPublish =
        read is CurrentVersionAbsent ||
        hasRetraction ||
        local10019 == null ||
        existingInfo == null ||
        existingInfo.pubkeyXOnly != expectedXOnly ||
        !usableLocalMints.every(
          (m) => existingInfo.findMint(m) != null,
        ) ||
        !existingInfo.relays.contains(_config.primaryRelayUrl);

    if (!needsPublish) {
      return;
    }

    final tags = buildNutzapInfoTags(
      walletPubkeyXOnly: expectedXOnly,
      mintUrls: mergedMints,
      relayUrls: mergedRelays,
      allowInsecureLocalhost: _config.allowInsecureLocalhost,
    );
    final now = _clock().millisecondsSinceEpoch ~/ 1000;
    final lastEventAt = math.max(
      math.max(retractionAt ?? 0, pendingRetractionAt ?? 0),
      winning10019?.createdAt ?? 0,
    );
    // When relays affirmatively report absence (e.g. a fresh-install
    // retraction ran without local wallet state, a retraction ran while local
    // storage was unreadable, or another device retracted the coordinate),
    // never replay an old cached event verbatim and bump past `now` as well so
    // a same-second NIP-09 coordinate deletion cannot reject the fresh
    // advertisement.
    final createdAt = read is CurrentVersionAbsent
        ? math.max(now + 1, lastEventAt + 1)
        : math.max(now, lastEventAt + 1);
    final unsigned = Event(
      _accountPubkey,
      WalletKind.nutzapInfo,
      tags,
      '',
      createdAt: createdAt,
    );
    final signed = await _signWalletEvent(unsigned);
    if (signed == null) return;

    final updated = state.copyWith(
      localNutzapInfoEventJson: jsonEncode(signed.toJson()),
    );
    await _saveState(updated);
    final outcome = await _publishWalletEvent(
      signed,
      targetRelays: hasRetraction ? _nostrClient.writableRelays : null,
    );
    if (outcome.acceptedByAll) {
      _clearPendingNutzapRetractionAt(signed.createdAt);
      if (retractionAt != null) {
        await _saveState(updated.copyWith(clearNutzapRetraction: true));
      }
    }
  }

  @override
  Future<WalletSnapshot> addMint(String mintUrl) => _enqueue(() async {
    final normalized = normalizeMintUrl(
      mintUrl,
      allowInsecureLocalhost: _config.allowInsecureLocalhost,
    );
    final supportsRestore = await _mintSupportsNut09(normalized);
    if (!supportsRestore) {
      throw const CashuException(
        'Mint does not advertise NUT-09 restore support',
      );
    }
    final activeKeysets = await _mintClientFor(
      normalized,
    ).getSupportedActiveKeysets();
    if (activeKeysets.isEmpty) {
      throw const CashuException(
        'Mint has no active supported sat keyset (00/01)',
      );
    }

    var state = await _loadState();
    final extraRelays = await _readAccountNip65Relays();
    final read = await _nostrClient.readCurrentVersion(
      kind: WalletKind.walletMetadata,
      pubkey: _accountPubkey,
      extraRelays: extraRelays,
    );
    if (read is CurrentVersionFailed) {
      throw const CashuException('Cannot settle wallet metadata before edit');
    }
    final local = _tryParseEventJson(state.localWalletEventJson);
    final winner = switch (read) {
      CurrentVersionFound(:final event) =>
        local == null ? event : pickNewerReplaceableEvent(event, local),
      _ => local,
    };
    if (winner != null && winner.id != local?.id) {
      final plaintext = await _signer.nip44Decrypt(
        _accountPubkey,
        winner.content,
      );
      if (plaintext == null || plaintext.isEmpty) {
        throw const CashuException(
          'Existing wallet metadata could not be decrypted',
        );
      }
      final payload = decodeWalletMetadataPlaintext(
        plaintext,
        allowInsecureLocalhost: _config.allowInsecureLocalhost,
      );
      state = _adoptWalletMetadata(state, winner, payload);
      await _saveState(state);
    }
    if (!state.mints.contains(normalized)) {
      state = await _publishWalletMetadata(
        state: state,
        privkeyHex: state.walletPrivkeyHex ?? generateEvenYPrivateKey(),
        mints: [...state.mints, normalized],
        replacedEvent: winner,
      );
    }

    if (_config.nutzapsEnabled) {
      await _ensureNutzapInfoSynced(state);
    }
    return _currentSnapshot;
  });

  WalletLocalState _adoptWalletMetadata(
    WalletLocalState state,
    Event event,
    WalletMetadataPayload payload,
  ) {
    // Payments locked to a displaced key stay claimable on this device.
    final priorKey = state.walletPrivkeyHex;
    return state.copyWith(
      walletPrivkeyHex: payload.privkeyHex,
      retiredPrivkeysHex: [
        ...state.retiredPrivkeysHex,
        if (priorKey != null &&
            priorKey != payload.privkeyHex &&
            !state.retiredPrivkeysHex.contains(priorKey))
          priorKey,
      ],
      mints: payload.mints,
      localWalletEventJson: jsonEncode(event.toJson()),
      signerDeclinedAutoInit: false,
    );
  }

  Future<WalletLocalState> _publishWalletMetadata({
    required WalletLocalState state,
    required String privkeyHex,
    required List<String> mints,
    required Event? replacedEvent,
  }) async {
    final plaintext = encodeWalletMetadataPlaintext(
      WalletMetadataPayload(privkeyHex: privkeyHex, mints: mints),
    );
    final encrypted = await _signer.nip44Encrypt(_accountPubkey, plaintext);
    if (encrypted == null) {
      throw const CashuException('Signer failed to encrypt wallet metadata');
    }
    final now = _clock().millisecondsSinceEpoch ~/ 1000;
    final previousTimestamp = replacedEvent?.createdAt ?? 0;
    final unsigned = Event(
      _accountPubkey,
      WalletKind.walletMetadata,
      const <List<String>>[],
      encrypted,
      createdAt: now > previousTimestamp ? now : previousTimestamp + 1,
    );
    final signed = await _signWalletEvent(unsigned);
    if (signed == null) {
      throw const CashuException('Signer failed to sign wallet metadata');
    }
    final updated = state.copyWith(
      walletPrivkeyHex: privkeyHex,
      mints: List<String>.unmodifiable(mints),
      localWalletEventJson: jsonEncode(signed.toJson()),
    );
    await _saveState(updated);
    await _publishWalletEvent(signed);
    return updated;
  }

  @override
  Future<WalletSnapshot> refresh() => _enqueue(() async {
    var state = await _loadState();
    // 1. Recover all unsettled WAL operations (including stranded D14 quotes)
    //    even before touching relays or the Lightning address server.
    state = await _reconcilePendingOperations(state);
    // The invoice can be paid in another app after its sheet is dismissed
    // or this process exits. Claim saved invoices even without a live sheet.
    for (final deposit in state.activeDepositQuotes) {
      try {
        await _claimDeposit(mintUrl: deposit.mintUrl, quoteId: deposit.quoteId);
      } on CashuMintHttpException {
        // Keep the quote for the next refresh if the mint cannot answer.
      }
    }
    state = await _loadState();
    // Import relay backups before checking their proofs at the mint. A relay
    // may still serve events this device has already spent.
    if (state.walletPrivkeyHex != null) {
      state = await _syncRemoteTokenEvents(state);
    }
    final pendingBackups = state.pendingProofBackups;
    state = await _reconcileProofStates(state);
    for (final bucket in pendingBackups.intersection(
      state.pendingProofBackups,
    )) {
      state = await _syncProofBackup(state, bucket);
    }
    if (state.walletPrivkeyHex != null) {
      // Collect incoming NIP-61 kind 9321 nutzaps only when enabled and not
      // in withdraw-only posture.
      if (_config.nutzapsEnabled && (_canSendZaps?.call() ?? true)) {
        if (state.nutzapRetractionAt != null ||
            _pendingNutzapRetractionAt != null) {
          await _ensureNutzapInfoSynced(state);
          state = await _loadState();
        }
        state = await _collectIncomingNutzaps(state);
      }
      // Register and collect D14 Lightning-address quotes if configured and
      // receiving is still permitted for this account posture.
      if (_lightningAddressClient != null && (_canSendZaps?.call() ?? true)) {
        state = await _syncLightningAddress(state);
      }
    }
    return _currentSnapshot;
  });

  @override
  Future<DepositQuote> createDepositQuote({
    required int amountSats,
    String? mintUrl,
  }) => _enqueue(() async {
    if (amountSats <= 0) {
      throw ArgumentError.value(amountSats, 'amountSats', 'Must be positive');
    }
    final state = await _loadState();
    final targetMint = _resolveMintUrl(state, mintUrl);
    if (!await _mintSupportsNut09(targetMint)) {
      throw const CashuException(
        'Mint does not advertise NUT-09 restore support',
      );
    }
    final client = _mintClientFor(targetMint);
    _requireActiveSession();
    final quote = await client.requestMintQuote(amount: amountSats);
    final deposit = DepositQuote(
      mintUrl: targetMint,
      quoteId: quote.quote,
      bolt11: quote.request,
      amountSats: amountSats,
      unit: 'sat',
      expiresAt: quote.expiry,
    );
    final quotes = <DepositQuote>[
      ...state.activeDepositQuotes.where(
        (q) => !(q.mintUrl == targetMint && q.quoteId == quote.quote),
      ),
      deposit,
    ];
    await _saveState(state.copyWith(activeDepositQuotes: quotes));
    return deposit;
  });

  @override
  Future<int> claimDeposit({
    required String mintUrl,
    required String quoteId,
  }) => _enqueue(() => _claimDeposit(mintUrl: mintUrl, quoteId: quoteId));

  Future<int> _claimDeposit({
    required String mintUrl,
    required String quoteId,
  }) async {
    final normalizedMint = normalizeMintUrl(
      mintUrl,
      allowInsecureLocalhost: _config.allowInsecureLocalhost,
    );
    var state = await _loadState();

    // Ask the mint for the quote state FIRST and settle recorded requests
    // SECOND so a request landing in between is never missed.
    final client = _mintClientFor(normalizedMint);
    final quote = await client.checkMintQuote(quoteId);

    final priorOps = state.pendingOperations
        .where(
          (op) =>
              (op.kind == PendingOperationKind.deposit ||
                  op.kind == PendingOperationKind.lightningAddressClaim) &&
              op.mintUrl == normalizedMint &&
              op.quoteId == quoteId,
        )
        .toList();

    if (quote.state == MintQuoteState.issued) {
      for (final op in priorOps) {
        final result = await _attemptRestoreOperation(state, op);
        state = result.state;
        if (result.recoveredAmount > 0) return result.recoveredAmount;
      }
      // An issued quote can be visible before all its signatures are
      // available to restore. Keep any saved outputs until recovery succeeds.
      if (priorOps.isEmpty) {
        final next = _removeDepositAndQuoteOps(state, normalizedMint, quoteId);
        if (next != state) await _saveState(next);
        return quote.amount ??
            decodeBolt11Invoice(quote.request).amountSats ??
            0;
      }
      return 0;
    }

    if (quote.state == MintQuoteState.unpaid) {
      // Nobody can pay an invoice the mint has expired. Stop asking about it
      // on every refresh once the grace window has passed.
      final expiry = quote.expiry;
      final nowSec = _clock().millisecondsSinceEpoch ~/ 1000;
      if (priorOps.isEmpty &&
          expiry != null &&
          nowSec > expiry + _config.unpaidQuoteExpiryGrace.inSeconds) {
        await _saveState(
          _removeDepositAndQuoteOps(state, normalizedMint, quoteId),
        );
      }
      return 0;
    }
    if (quote.state != MintQuoteState.paid) return 0;

    // Settle any still-active prior request before creating a new one.
    final nowMs = _clock().millisecondsSinceEpoch;
    for (final op in priorOps) {
      final stillInGrace =
          op.firstEmptyRestoreAtMs == null ||
          nowMs - op.firstEmptyRestoreAtMs! <
              _config.emptyRestoreGrace.inMilliseconds;
      if (stillInGrace) {
        final result = await _attemptRestoreOperation(state, op);
        state = result.state;
        if (result.recoveredAmount > 0) {
          state = _removeDepositAndQuoteOps(state, normalizedMint, quoteId);
          await _saveState(state);
          return result.recoveredAmount;
        }
        // Still waiting inside grace window — skip duplicate request.
        return 0;
      }
    }

    final amountSats =
        quote.claimableAmount ??
        state.activeDepositQuotes
            .where((q) => q.mintUrl == normalizedMint && q.quoteId == quoteId)
            .map((q) => q.amountSats)
            .firstOrNull;
    if (amountSats == null || amountSats <= 0) {
      throw const CashuException('Deposit quote missing satoshi amount');
    }

    return _mintQuoteWithWal(
      state: state,
      mintUrl: normalizedMint,
      quoteId: quoteId,
      amountSats: amountSats,
      kind: PendingOperationKind.deposit,
    );
  }

  Future<int> _mintQuoteWithWal({
    required WalletLocalState state,
    required String mintUrl,
    required String quoteId,
    required int amountSats,
    required PendingOperationKind kind,
    String? nut20PrivkeyHex,
    String? expectedLockPubkey,
  }) async {
    final keyset = await _getActiveSatKeyset(mintUrl);
    final amounts = splitAmountIntoPowersOfTwo(amountSats);
    final blinded = createBlindedOutputs(amounts: amounts, keysetId: keyset.id);

    final op = PendingMintOperation(
      id: randomHex(16),
      kind: kind,
      mintUrl: mintUrl,
      unit: 'sat',
      outputs: blinded.pending,
      createdAtMs: _clock().millisecondsSinceEpoch,
      quoteId: quoteId,
      amountSats: amountSats,
    );
    var current = state.copyWith(
      pendingOperations: <PendingMintOperation>[...state.pendingOperations, op],
    );
    await _saveState(current);

    final signature = nut20PrivkeyHex == null
        ? null
        : signNut20MintQuote(
            quoteId: quoteId,
            outputs: blinded.messages,
            privateKeyHex: nut20PrivkeyHex,
            expectedLockPubkey: expectedLockPubkey,
          );

    try {
      _requireActiveSession();
      final sigs = await _mintClientFor(mintUrl).mintTokens(
        quoteId: quoteId,
        outputs: blinded.messages,
        signature: signature,
      );
      final keysetsById = await _ensureKeysetsLoaded(mintUrl, <String>[
        keyset.id,
      ]);
      final proofs = unblindPendingOutputs(
        pendingOutputs: blinded.pending,
        signatures: sigs,
        keysetsById: keysetsById,
      );
      current = await _commitProofMutation(
        state: current,
        mintUrl: mintUrl,
        unit: 'sat',
        addedProofs: proofs,
        removedSecrets: const <String>[],
        completedOperationId: op.id,
        clearQuoteId: quoteId,
        pendingHistory: PendingHistoryEntry(
          id: randomHex(12),
          bucketKey: WalletLocalState.bucketKey(mintUrl, 'sat'),
          direction: WalletHistoryDirection.incoming,
          amount: amountSats,
          unit: 'sat',
          mintUrl: mintUrl,
        ),
      );
      return amountSats;
    } on CashuMintHttpException {
      // Keep the WAL record so the next refresh settles via NUT-09 restore
      // even after a refusal (e.g. quoteAlreadyIssued on retry).
      rethrow;
    }
  }

  @override
  Future<int> redeemCashuToken(String encodedToken) => _enqueue(() async {
    final meta = inspectCashuToken(encodedToken);
    final mintUrl = normalizeMintUrl(
      meta.mint,
      allowInsecureLocalhost: _config.allowInsecureLocalhost,
    );
    if (!await _mintSupportsNut09(mintUrl)) {
      throw const CashuException(
        'Mint does not advertise NUT-09 restore support',
      );
    }
    final client = _mintClientFor(mintUrl);
    final keysetInfos = await client.getKeysets();
    final token = decodeCashuToken(
      encodedToken,
      knownKeysetIds: keysetInfos.map((k) => k.id).toList(),
    );
    if (token.unit != 'sat') {
      throw CashuException('Unsupported token unit: ${token.unit}');
    }
    final feeMap = <String, int>{
      for (final k in keysetInfos) k.id: k.inputFeePpk,
    };
    final inputTotal = token.totalAmount;
    final fee = computeInputFee(token.proofs, feeMap);
    final netAmount = inputTotal - fee;
    if (netAmount <= 0) {
      throw const CashuException('Token amount does not cover mint input fees');
    }

    var state = await _loadState();
    final keyset = await _getActiveSatKeyset(mintUrl);
    final blinded = createBlindedOutputs(
      amounts: splitAmountIntoPowersOfTwo(netAmount),
      keysetId: keyset.id,
    );

    final op = PendingMintOperation(
      id: randomHex(16),
      kind: PendingOperationKind.swap,
      mintUrl: mintUrl,
      unit: 'sat',
      outputs: blinded.pending,
      inputSecrets: token.proofs.map((proof) => proof.secret).toList(),
      createdAtMs: _clock().millisecondsSinceEpoch,
      amountSats: netAmount,
    );
    state = state.copyWith(
      pendingOperations: <PendingMintOperation>[...state.pendingOperations, op],
    );
    await _saveState(state);

    _requireActiveSession();
    final List<BlindSignature> sigs;
    try {
      sigs = await client.swap(
        inputs: token.proofs,
        outputs: blinded.messages,
      );
    } on CashuMintHttpException catch (error) {
      await _settleRefusedSwap(state, op, error);
      rethrow;
    }
    final keysetsById = await _ensureKeysetsLoaded(mintUrl, <String>[
      keyset.id,
    ]);
    final proofs = unblindPendingOutputs(
      pendingOutputs: blinded.pending,
      signatures: sigs,
      keysetsById: keysetsById,
    );
    state = await _commitProofMutation(
      state: state.copyWith(
        clearPendingExport: state.pendingExportedToken == encodedToken.trim(),
      ),
      mintUrl: mintUrl,
      unit: 'sat',
      addedProofs: proofs,
      removedSecrets: const <String>[],
      completedOperationId: op.id,
      pendingHistory: PendingHistoryEntry(
        id: randomHex(12),
        bucketKey: WalletLocalState.bucketKey(mintUrl, 'sat'),
        direction: WalletHistoryDirection.incoming,
        amount: netAmount,
        unit: 'sat',
        mintUrl: mintUrl,
        memo: token.memo,
      ),
    );
    return netAmount;
  });

  @override
  TokenRedeemPreview inspectTokenForRedeem(String encodedToken) {
    final trimmed = encodedToken.trim();
    if (trimmed.isEmpty) {
      throw const CashuTokenCodecException('Cashu token must not be empty');
    }
    final inspected = inspectCashuToken(trimmed);
    final normalizedMint = normalizeMintUrl(
      inspected.mint,
      allowInsecureLocalhost: _config.allowInsecureLocalhost,
    );
    final configuredMints = _state?.mints ?? _currentSnapshot.mints;
    return TokenRedeemPreview(
      encodedToken: trimmed,
      mintUrl: normalizedMint,
      amountSats: inspected.totalAmount,
      unit: inspected.unit.toLowerCase(),
      isConfiguredMint: configuredMints.contains(normalizedMint),
    );
  }

  @override
  Future<String> exportCashuToken({
    required int amountSats,
    String? mintUrl,
    String? memo,
  }) => _enqueue(() async {
    if (amountSats <= 0) {
      throw ArgumentError.value(amountSats, 'amountSats', 'Must be positive');
    }
    var state = await _loadState();
    if (state.pendingExportedToken != null) {
      throw StateError(
        'The previous export is still outstanding',
      );
    }
    final targetMint = _resolveSpendMintUrl(state, mintUrl);
    final bucket = _bucketProofs(state, targetMint, 'sat');
    final feeMap = await _ensureKeysetFees(targetMint);
    final selection = selectProofsForAmount(
      available: bucket,
      targetAmount: amountSats,
      inputFeePpkByKeysetId: feeMap,
    );
    if (selection == null) {
      throw const CashuException('Insufficient balance for export');
    }

    final keyset = await _getActiveSatKeyset(targetMint);
    final changeAmount = selection.inputTotal - amountSats - selection.fee;
    final sendBlinded = createBlindedOutputs(
      amounts: splitAmountIntoPowersOfTwo(amountSats),
      keysetId: keyset.id,
    );
    final changeBlinded = createBlindedOutputs(
      amounts: splitAmountIntoPowersOfTwo(changeAmount),
      keysetId: keyset.id,
    );
    final allMessages = <BlindedMessage>[
      ...sendBlinded.messages,
      ...changeBlinded.messages,
    ];
    final allPending = <PendingBlindedOutput>[
      ...sendBlinded.pending,
      ...changeBlinded.pending,
    ];
    final inputSecrets = selection.selected.map((p) => p.secret).toList();
    final op = PendingMintOperation(
      id: randomHex(16),
      kind: PendingOperationKind.swap,
      mintUrl: targetMint,
      unit: 'sat',
      outputs: allPending,
      inputSecrets: inputSecrets,
      createdAtMs: _clock().millisecondsSinceEpoch,
      amountSats: amountSats,
    );
    state = state.copyWith(
      pendingOperations: <PendingMintOperation>[...state.pendingOperations, op],
    );
    await _saveState(state);

    _requireActiveSession();
    final List<BlindSignature> sigs;
    try {
      sigs = await _mintClientFor(targetMint).swap(
        inputs: selection.selected,
        outputs: allMessages,
      );
    } on CashuMintHttpException catch (error) {
      await _settleRefusedSwap(state, op, error);
      rethrow;
    }
    final keysetsById = await _ensureKeysetsLoaded(targetMint, <String>[
      keyset.id,
    ]);
    final allProofs = unblindPendingOutputs(
      pendingOutputs: allPending,
      signatures: sigs,
      keysetsById: keysetsById,
    );
    final sendProofs = allProofs.sublist(0, sendBlinded.pending.length);
    final changeProofs = allProofs.sublist(sendBlinded.pending.length);
    final exported = encodeCashuTokenV4(
      CashuToken(
        mint: targetMint,
        unit: 'sat',
        proofs: sendProofs,
        memo: memo,
      ),
    );

    state = await _commitProofMutation(
      state: state.copyWith(pendingExportedToken: exported),
      mintUrl: targetMint,
      unit: 'sat',
      addedProofs: changeProofs,
      removedSecrets: inputSecrets,
      completedOperationId: op.id,
      pendingHistory: PendingHistoryEntry(
        id: randomHex(12),
        bucketKey: WalletLocalState.bucketKey(targetMint, 'sat'),
        direction: WalletHistoryDirection.outgoing,
        amount: amountSats,
        unit: 'sat',
        mintUrl: targetMint,
        memo: memo,
      ),
    );
    return exported;
  });

  @override
  String? get pendingExportedToken => _state?.pendingExportedToken;

  @override
  Future<bool> checkExportedToken() => _enqueue(() async {
    final state = await _loadState();
    final exported = state.pendingExportedToken;
    if (exported == null) return true;

    final mintUrl = normalizeMintUrl(
      inspectCashuToken(exported).mint,
      allowInsecureLocalhost: _config.allowInsecureLocalhost,
    );
    final client = _mintClientFor(mintUrl);
    final keysets = await client.getKeysets();
    final token = decodeCashuToken(
      exported,
      knownKeysetIds: keysets.map((keyset) => keyset.id),
    );
    final spent = await _inputsHaveSpendState(
      client,
      token.proofs.map((proof) => proof.secret),
      ProofSpendState.spent,
    );
    if (spent) await _saveState(state.copyWith(clearPendingExport: true));
    return spent;
  });

  @override
  Future<MeltQuotePreview> previewWithdrawInvoice({
    required String bolt11,
    String? mintUrl,
  }) => _enqueue(() async {
    final trimmed = bolt11.trim();
    final decoded = decodeBolt11Invoice(trimmed);
    final expectedSats = decoded.amountSats;
    if (expectedSats == null || expectedSats <= 0) {
      throw const CashuException(
        'Invoice must specify a positive whole-satoshi amount',
      );
    }
    final state = await _loadState();
    final targetMint = _resolveSpendMintUrl(state, mintUrl);
    final quote = await _mintClientFor(targetMint).requestMeltQuote(
      request: trimmed,
    );
    if (quote.amount != expectedSats) {
      throw CashuException(
        'Melt quote amount (${quote.amount}) did not match invoice '
        '($expectedSats)',
      );
    }
    return MeltQuotePreview(
      mintUrl: targetMint,
      quoteId: quote.quote,
      bolt11: trimmed,
      amountSats: quote.amount,
      feeReserveSats: quote.feeReserve,
      unit: quote.unit ?? 'sat',
    );
  });

  @override
  Future<ZapPaymentResult> meltToInvoice({
    required String bolt11,
    String? mintUrl,
  }) => _enqueue(() async {
    final Bolt11Invoice decoded;
    try {
      decoded = decodeBolt11Invoice(bolt11);
    } on CashuException catch (error) {
      return ZapPaymentResult(
        outcome: PaymentOutcome.failed,
        amountSats: 0,
        rail: ZapRail.lightningMelt,
        failure: WalletPaymentFailure.invalidInput,
        errorMessage: error.message,
      );
    }
    final expectedSats = decoded.amountSats;
    if (expectedSats == null || expectedSats <= 0) {
      return const ZapPaymentResult(
        outcome: PaymentOutcome.failed,
        amountSats: 0,
        rail: ZapRail.lightningMelt,
        failure: WalletPaymentFailure.invalidInput,
        errorMessage: 'Invoice must specify a positive whole-satoshi amount',
      );
    }
    final state = await _loadState();
    final paymentKey = decoded.paymentHashHex ?? bolt11.trim().toLowerCase();
    final inFlight = _findPendingMelt(state, paymentKey);
    if (inFlight != null) return _reconcileMelt(state, inFlight);
    final targetMint = _resolveSpendMintUrl(state, mintUrl);
    return _executeMelt(
      state: state,
      mintUrl: targetMint,
      bolt11: bolt11,
      expectedAmountSats: expectedSats,
      paymentKey: paymentKey,
    );
  });

  @override
  Future<ZapPaymentResult?> resumeZap(ZapTarget target) => _enqueue(() async {
    return _resumeZap(await _loadState(), target.targetLockKey);
  });

  @override
  Future<void> acknowledgeZap(ZapTarget target, String confirmationId) =>
      _enqueue(() async {
        final state = await _loadState();
        final key = target.targetLockKey;
        if (state.unacknowledgedZaps[key]?.id != confirmationId) return;
        await _saveState(
          state.copyWith(
            unacknowledgedZaps: {...state.unacknowledgedZaps}..remove(key),
          ),
        );
      });

  Future<ZapPaymentResult?> _resumeZap(
    WalletLocalState state,
    String key,
  ) async {
    final paid = state.unacknowledgedZaps[key];
    if (paid != null) {
      return ZapPaymentResult(
        outcome: PaymentOutcome.paid,
        amountSats: paid.amountSats,
        confirmationId: paid.id,
      );
    }
    final nutzap = _findBlockingNutzapOp(state, key);
    if (nutzap != null) return _settleBlockingNutzap(nutzap);
    final melt = _findPendingMelt(state, key);
    if (melt != null) return _reconcileMelt(state, melt);
    return null;
  }

  WalletLocalState _rememberPaidZap(
    WalletLocalState state,
    PendingMintOperation op,
  ) {
    final key = op.targetLockKey;
    // Zap targets use a:, e: or p: keys. A withdrawal uses its payment hash.
    if (key == null || !key.contains(':')) return state;
    return state.copyWith(
      unacknowledgedZaps: {
        ...state.unacknowledgedZaps,
        key: (id: op.id, amountSats: op.amountSats),
      },
    );
  }

  @override
  Future<ZapPaymentResult> sendZap({
    required ZapTarget target,
    required int amountSats,
    String comment = '',
  }) async {
    if (_canSendZaps != null && !_canSendZaps()) {
      return ZapPaymentResult(
        outcome: PaymentOutcome.failed,
        amountSats: amountSats,
        failure: WalletPaymentFailure.sendingDisabled,
      );
    }
    if (amountSats <= 0) {
      return const ZapPaymentResult(
        outcome: PaymentOutcome.failed,
        amountSats: 0,
        failure: WalletPaymentFailure.invalidInput,
        errorMessage: 'Zap amount must be positive',
      );
    }

    return _enqueue(() async {
      final state = await _loadState();
      final previous = await _resumeZap(state, target.targetLockKey);
      if (previous != null) return previous;

      // 1. Try same-mint NIP-61 Nutzap when D8 nutzaps are enabled.
      if (_config.nutzapsEnabled && state.walletPrivkeyHex != null) {
        final recipientInfo = await _fetchRecipientNutzapInfo(
          target.recipientPubkey,
        );
        if (recipientInfo != null) {
          final sharedMint = await _findSharedNut09MintWithBalance(
            state: state,
            recipientInfo: recipientInfo,
            amountSats: amountSats,
          );
          if (sharedMint != null) {
            return _sendNutzap(
              state: state,
              target: target,
              recipientInfo: recipientInfo,
              mintEntry: sharedMint,
              amountSats: amountSats,
              comment: comment,
            );
          }
        }
      }

      // 2. Fallback to NIP-57 Lightning Zap melt if recipient has lud16/lud06.
      if ((target.recipientLud16 == null ||
              target.recipientLud16!.trim().isEmpty) &&
          (target.recipientLud06 == null ||
              target.recipientLud06!.trim().isEmpty)) {
        return ZapPaymentResult(
          outcome: PaymentOutcome.failed,
          amountSats: amountSats,
          failure: WalletPaymentFailure.recipientUnavailable,
        );
      }

      return _sendLightningZapMelt(
        state: state,
        target: target,
        amountSats: amountSats,
        comment: comment,
      );
    });
  }

  /// Settles the WAL record of a swap the mint explicitly refused.
  ///
  /// A refusal can follow an earlier copy of the request that went through,
  /// so restore once first. When nothing restores and the mint says another
  /// transaction already spent the inputs, these outputs can never be signed:
  /// drop the record so it does not stay unsettled forever. Incoming Nutzap
  /// collection applies the same rule.
  Future<void> _settleRefusedSwap(
    WalletLocalState state,
    PendingMintOperation op,
    CashuMintHttpException error,
  ) async {
    if (!error.isMintRefusal || error.isPendingMintError) return;
    try {
      final restored = await _attemptRestoreOperation(state, op);
      if (restored.recoveredAmount == 0 &&
          error.mintErrorCode == CashuMintErrorCode.proofsAlreadySpent) {
        await _saveState(_removePendingOp(restored.state, op.id));
      }
    } on CashuException {
      // Refresh retries the restore while the record remains.
    }
  }

  PendingMintOperation? _findBlockingNutzapOp(
    WalletLocalState state,
    String targetLockKey,
  ) {
    final nowMs = _clock().millisecondsSinceEpoch;
    for (final op in state.pendingOperations) {
      if (op.kind != PendingOperationKind.nutzapLock) continue;
      if (op.targetLockKey != targetLockKey) continue;
      // Do not block forever on an unreachable mint (1 hour cap), though the
      // WAL record stays for background recovery.
      if (nowMs - op.createdAtMs <
          _config.unsettledTargetBlockWindow.inMilliseconds) {
        return op;
      }
    }
    return null;
  }

  Future<ZapPaymentResult> _settleBlockingNutzap(
    PendingMintOperation op,
  ) async {
    var state = await _loadState();
    // State 3: already signed, retry relay publish.
    if (op.signedNutzapEventJson != null) {
      final event = _tryParseEventJson(op.signedNutzapEventJson);
      if (event != null) {
        final outcome = await _publishWalletEvent(
          event,
          targetRelays: op.recipientRelays.isEmpty ? null : op.recipientRelays,
        );
        if (outcome.acceptedByAny) {
          state = _rememberPaidZap(_removePendingOp(state, op.id), op);
          await _saveState(state);
          return ZapPaymentResult(
            outcome: PaymentOutcome.paid,
            amountSats: op.amountSats,
            rail: ZapRail.nutzap,
            eventId: event.id,
            confirmationId: op.id,
          );
        }
      }
      return ZapPaymentResult(
        outcome: PaymentOutcome.pending,
        amountSats: op.amountSats,
        rail: ZapRail.nutzap,
        errorMessage: 'Previous nutzap is awaiting relay delivery',
      );
    }

    // State 2: already locked, sign & publish.
    if (op.lockedProofs.isNotEmpty) {
      return _signAndPublishNutzapOp(state, op);
    }

    // State 1: lock swap in flight — attempt NUT-09 restore.
    final restored = await _attemptRestoreOperation(state, op);
    state = restored.state;
    final updatedOp = state.pendingOperations
        .where((item) => item.id == op.id)
        .firstOrNull;
    if (updatedOp != null && updatedOp.lockedProofs.isNotEmpty) {
      return _signAndPublishNutzapOp(state, updatedOp);
    }
    if (state.unacknowledgedZaps[op.targetLockKey] case final paid?) {
      return ZapPaymentResult(
        outcome: PaymentOutcome.paid,
        amountSats: paid.amountSats,
        rail: ZapRail.nutzap,
        confirmationId: paid.id,
      );
    }
    return ZapPaymentResult(
      outcome: PaymentOutcome.pending,
      amountSats: op.amountSats,
      rail: ZapRail.nutzap,
      errorMessage: 'Previous nutzap is still settling',
    );
  }

  Future<NutzapReceiveInfo?> _fetchRecipientNutzapInfo(
    String recipientPubkey,
  ) async {
    final read = await _nostrClient.readCurrentVersion(
      kind: WalletKind.nutzapInfo,
      pubkey: recipientPubkey.toLowerCase(),
    );
    if (read is! CurrentVersionFound) return null;
    return parseNutzapReceiveInfo(
      read.event,
      allowInsecureLocalhost: _config.allowInsecureLocalhost,
    );
  }

  Future<NutzapMintEntry?> _findSharedNut09MintWithBalance({
    required WalletLocalState state,
    required NutzapReceiveInfo recipientInfo,
    required int amountSats,
  }) async {
    for (final entry in recipientInfo.mints) {
      if (!entry.units.contains('sat')) continue;
      final bucket = _bucketProofs(state, entry.normalizedUrl, 'sat');
      if (bucket.isEmpty) continue;
      final feeMap = await _ensureKeysetFees(entry.normalizedUrl);
      final selection = selectProofsForAmount(
        available: bucket,
        targetAmount: amountSats,
        inputFeePpkByKeysetId: feeMap,
      );
      if (selection == null) continue;
      if (await _mintSupports(entry.normalizedUrl, const [9, 11, 12])) {
        return entry;
      }
    }
    return null;
  }

  Future<ZapPaymentResult> _sendNutzap({
    required WalletLocalState state,
    required ZapTarget target,
    required NutzapReceiveInfo recipientInfo,
    required NutzapMintEntry mintEntry,
    required int amountSats,
    required String comment,
  }) async {
    final mintUrl = mintEntry.normalizedUrl;
    final bucket = _bucketProofs(state, mintUrl, 'sat');
    final feeMap = await _ensureKeysetFees(mintUrl);
    final selection = selectProofsForAmount(
      available: bucket,
      targetAmount: amountSats,
      inputFeePpkByKeysetId: feeMap,
    );
    if (selection == null) {
      return ZapPaymentResult(
        outcome: PaymentOutcome.failed,
        amountSats: amountSats,
        rail: ZapRail.nutzap,
        failure: WalletPaymentFailure.insufficientBalance,
      );
    }

    final keyset = await _getActiveSatKeyset(mintUrl);
    final lockedBlinded = createBlindedOutputs(
      amounts: splitAmountIntoPowersOfTwo(amountSats),
      keysetId: keyset.id,
      lockPubkeyHex: recipientInfo.lockPubkey,
    );
    final changeAmount = selection.inputTotal - amountSats - selection.fee;
    final changeBlinded = createBlindedOutputs(
      amounts: splitAmountIntoPowersOfTwo(changeAmount),
      keysetId: keyset.id,
    );

    final allMessages = <BlindedMessage>[
      ...lockedBlinded.messages,
      ...changeBlinded.messages,
    ];
    final allPending = <PendingBlindedOutput>[
      ...lockedBlinded.pending,
      ...changeBlinded.pending,
    ];
    final inputSecrets = selection.selected.map((p) => p.secret).toList();
    final recipientRelays = recipientInfo.relays.isEmpty
        ? [_config.primaryRelayUrl]
        : recipientInfo.relays;

    var op = PendingMintOperation(
      id: randomHex(16),
      kind: PendingOperationKind.nutzapLock,
      mintUrl: mintUrl,
      unit: 'sat',
      outputs: allPending,
      inputSecrets: inputSecrets,
      createdAtMs: _clock().millisecondsSinceEpoch,
      targetLockKey: target.targetLockKey,
      recipientPubkey: target.recipientPubkey.toLowerCase(),
      recipientMintRawUrl: mintEntry.rawUrl,
      recipientRelays: recipientRelays,
      videoEventId: target.videoEventId,
      videoAddressableCoord: target.videoAddressableCoord,
      videoKind: target.videoKind,
      comment: comment,
      amountSats: amountSats,
    );
    var current = state.copyWith(
      pendingOperations: <PendingMintOperation>[...state.pendingOperations, op],
    );
    await _saveState(current);

    final List<BlindSignature> sigs;
    try {
      _requireActiveSession();
      sigs = await _mintClientFor(mintUrl).swap(
        inputs: selection.selected,
        outputs: allMessages,
      );
    } on CashuMintHttpException catch (error) {
      if (error.isMintRefusal && !error.isPendingMintError) {
        // Explicit refusal (and not pending) -> check restore once before
        // declaring failed, because a prior attempt may have gone through.
        final restored = await _attemptRestoreOperation(current, op);
        current = restored.state;
        final updatedOp = current.pendingOperations
            .where((item) => item.id == op.id)
            .firstOrNull;
        if (updatedOp != null && updatedOp.lockedProofs.isNotEmpty) {
          return _signAndPublishNutzapOp(current, updatedOp);
        }
        if (updatedOp == null) {
          return ZapPaymentResult(
            outcome: PaymentOutcome.failed,
            amountSats: amountSats,
            rail: ZapRail.nutzap,
            errorMessage: error.message,
          );
        }
      }
      // Request may still arrive at the mint -> pending, never failed!
      return ZapPaymentResult(
        outcome: PaymentOutcome.pending,
        amountSats: amountSats,
        rail: ZapRail.nutzap,
        errorMessage: error.message,
      );
    }

    final keysetsById = await _ensureKeysetsLoaded(mintUrl, <String>[
      keyset.id,
    ]);
    final allProofs = unblindPendingOutputs(
      pendingOutputs: allPending,
      signatures: sigs,
      keysetsById: keysetsById,
    );
    final lockedProofs = allProofs.sublist(0, lockedBlinded.pending.length);
    final changeProofs = allProofs.sublist(lockedBlinded.pending.length);

    // Commit change + remove inputs + advance WAL record to state 2 (locked).
    op = op.copyWith(lockedProofs: lockedProofs);
    current = await _commitProofMutation(
      state: _replacePendingOp(current, op),
      mintUrl: mintUrl,
      unit: 'sat',
      addedProofs: changeProofs,
      removedSecrets: inputSecrets,
      pendingHistory: PendingHistoryEntry(
        id: randomHex(12),
        bucketKey: WalletLocalState.bucketKey(mintUrl, 'sat'),
        direction: WalletHistoryDirection.outgoing,
        amount: amountSats,
        unit: 'sat',
        mintUrl: mintUrl,
        memo: comment,
      ),
    );
    return _signAndPublishNutzapOp(current, op, feeSats: selection.fee);
  }

  Future<ZapPaymentResult> _signAndPublishNutzapOp(
    WalletLocalState state,
    PendingMintOperation op, {
    int feeSats = 0,
  }) async {
    if (op.lockedProofs.any((proof) => proof.dleq == null)) {
      return ZapPaymentResult(
        outcome: PaymentOutcome.pending,
        amountSats: op.amountSats,
        rail: ZapRail.nutzap,
        errorMessage: 'Mint did not return the required proof verification',
      );
    }
    final tags = buildNutzapTags(
      lockedProofs: op.lockedProofs,
      recipientMintRawUrl: op.recipientMintRawUrl ?? op.mintUrl,
      recipientPubkey: op.recipientPubkey!,
      relayHint: _config.primaryRelayUrl,
      unit: op.unit,
      videoEventId: op.videoEventId,
      videoAddressableCoord: op.videoAddressableCoord,
      videoKind: op.videoKind,
    );
    final unsigned = Event(_accountPubkey, WalletKind.nutzap, tags, op.comment);
    final Event? signed;
    try {
      signed = await _signWalletEvent(unsigned);
    } on Object {
      // Keep locked proofs in WAL so next load retries signing.
      return ZapPaymentResult(
        outcome: PaymentOutcome.pending,
        amountSats: op.amountSats,
        rail: ZapRail.nutzap,
        feeSats: feeSats,
        errorMessage: 'Nutzap locked; awaiting signature to deliver',
      );
    }
    if (signed == null) {
      return ZapPaymentResult(
        outcome: PaymentOutcome.pending,
        amountSats: op.amountSats,
        rail: ZapRail.nutzap,
        feeSats: feeSats,
        errorMessage: 'Nutzap locked; signer unavailable to deliver',
      );
    }

    // Advance WAL to state 3 (signed, awaiting relay delivery).
    final signedOp = op.copyWith(
      signedNutzapEventJson: jsonEncode(signed.toJson()),
    );
    var current = _replacePendingOp(state, signedOp);
    await _saveState(current);

    final outcome = await _publishWalletEvent(
      signed,
      targetRelays: op.recipientRelays.isEmpty ? null : op.recipientRelays,
    );
    if (!outcome.acceptedByAny) {
      return ZapPaymentResult(
        outcome: PaymentOutcome.pending,
        amountSats: op.amountSats,
        rail: ZapRail.nutzap,
        feeSats: feeSats,
        eventId: signed.id,
        errorMessage: 'Nutzap signed; awaiting relay delivery',
      );
    }

    current = _rememberPaidZap(_removePendingOp(current, op.id), op);
    await _saveState(current);
    return ZapPaymentResult(
      outcome: PaymentOutcome.paid,
      amountSats: op.amountSats,
      rail: ZapRail.nutzap,
      feeSats: feeSats,
      eventId: signed.id,
      confirmationId: op.id,
    );
  }

  Future<ZapPaymentResult> _sendLightningZapMelt({
    required WalletLocalState state,
    required ZapTarget target,
    required int amountSats,
    required String comment,
  }) async {
    final ({String endpointUrl, LnurlPayMetadata metadata}) resolved;
    try {
      resolved = await _lnurlClient.fetchPayMetadata(
        lud16: target.recipientLud16,
        lud06: target.recipientLud06,
      );
    } on LnurlZapException catch (error) {
      return ZapPaymentResult(
        outcome: PaymentOutcome.failed,
        amountSats: amountSats,
        rail: ZapRail.lightningMelt,
        errorMessage: error.message,
      );
    }

    Event? signed9734;
    if (resolved.metadata.allowsNostr) {
      final recipientRelays = await _readNip65WriteRelaysFor(
        target.recipientPubkey,
      );
      final relays = <String>{
        _config.primaryRelayUrl,
        ...recipientRelays,
      }.toList();
      final unsigned = buildUnsignedZapRequest9734(
        senderPubkey: _accountPubkey,
        target: target,
        amountSats: amountSats,
        relays: relays,
        comment: comment,
        lnurl: Zap.encodeLnurlLink(resolved.endpointUrl),
      );
      try {
        signed9734 = await _signWalletEvent(unsigned);
      } on Object {
        return ZapPaymentResult(
          outcome: PaymentOutcome.failed,
          amountSats: amountSats,
          rail: ZapRail.lightningMelt,
          errorMessage: 'Signer declined NIP-57 zap request',
        );
      }
      if (signed9734 == null) {
        return ZapPaymentResult(
          outcome: PaymentOutcome.failed,
          amountSats: amountSats,
          rail: ZapRail.lightningMelt,
          errorMessage: 'Signer could not sign NIP-57 zap request',
        );
      }
    }

    // Request invoice and verify exact amount BEFORE touching wallet proofs.
    final ({String bolt11, Bolt11Invoice decoded}) invoice;
    try {
      invoice = await _lnurlClient.requestVerifiedInvoice(
        metadata: resolved.metadata,
        amountSats: amountSats,
        signedZapRequest9734: signed9734,
        comment: comment,
      );
    } on LnurlZapException catch (error) {
      return ZapPaymentResult(
        outcome: PaymentOutcome.failed,
        amountSats: amountSats,
        rail: ZapRail.lightningMelt,
        errorMessage: error.message,
      );
    }

    // Pick a mint with enough balance for amountSats + fee reserve.
    final candidateMint = _pickMintWithHighestSatBalance(state);
    if (candidateMint == null) {
      return ZapPaymentResult(
        outcome: PaymentOutcome.failed,
        amountSats: amountSats,
        rail: ZapRail.lightningMelt,
        failure: WalletPaymentFailure.insufficientBalance,
      );
    }

    return _executeMelt(
      state: state,
      mintUrl: candidateMint,
      bolt11: invoice.bolt11,
      expectedAmountSats: amountSats,
      paymentKey: target.targetLockKey,
      zapRequestEventId: signed9734?.id,
      comment: comment,
    );
  }

  Future<ZapPaymentResult> _executeMelt({
    required WalletLocalState state,
    required String mintUrl,
    required String bolt11,
    required int expectedAmountSats,
    required String paymentKey,
    String? zapRequestEventId,
    String comment = '',
  }) async {
    final client = _mintClientFor(mintUrl);
    final MeltQuote meltQuote;
    try {
      meltQuote = await client.requestMeltQuote(request: bolt11);
    } on CashuException catch (error) {
      return ZapPaymentResult(
        outcome: PaymentOutcome.failed,
        amountSats: expectedAmountSats,
        rail: ZapRail.lightningMelt,
        errorMessage: error.message,
      );
    }

    // Cap the melt strictly at the expected invoice amount.
    if (meltQuote.amount != expectedAmountSats) {
      return ZapPaymentResult(
        outcome: PaymentOutcome.failed,
        amountSats: expectedAmountSats,
        rail: ZapRail.lightningMelt,
        errorMessage: 'Mint melt quote amount does not match invoice',
      );
    }

    final requiredTotal = meltQuote.amount + meltQuote.feeReserve;
    final bucket = _bucketProofs(state, mintUrl, 'sat');
    final feeMap = await _ensureKeysetFees(mintUrl);
    final selection = selectProofsForAmount(
      available: bucket,
      targetAmount: requiredTotal,
      inputFeePpkByKeysetId: feeMap,
    );
    if (selection == null) {
      return ZapPaymentResult(
        outcome: PaymentOutcome.failed,
        amountSats: expectedAmountSats,
        rail: ZapRail.lightningMelt,
        failure: WalletPaymentFailure.insufficientBalance,
      );
    }

    final maximumChange =
        selection.inputTotal - meltQuote.amount - selection.fee;
    // Cashu inputs are indivisible. Change includes any over-selection as
    // well as the unused fee reserve, even when the fee reserve is zero.
    final blankCount = maximumChange.bitLength;
    if (blankCount > 0 && !await _mintSupports(mintUrl, const [8, 9])) {
      return ZapPaymentResult(
        outcome: PaymentOutcome.failed,
        amountSats: expectedAmountSats,
        rail: ZapRail.lightningMelt,
        errorMessage: 'Mint does not support change recovery',
      );
    }

    final blankOutputs = <PendingBlindedOutput>[];
    if (blankCount > 0) {
      final keyset = await _getActiveSatKeyset(mintUrl);
      for (var i = 0; i < blankCount; i++) {
        final blinded = blindMessage(
          secret: randomHex(32),
          amount: 0,
          keysetId: keyset.id,
        );
        blankOutputs.add(
          PendingBlindedOutput(
            amount: 0,
            keysetId: keyset.id,
            b_: blinded.message.b_,
            secret: blinded.secret,
            blindingFactorHex: blinded.blindingFactorHex,
          ),
        );
      }
    }

    final op = PendingMintOperation(
      id: randomHex(16),
      kind: PendingOperationKind.melt,
      mintUrl: mintUrl,
      unit: 'sat',
      outputs: blankOutputs,
      inputSecrets: selection.selected.map((p) => p.secret).toList(),
      quoteId: meltQuote.quote,
      targetLockKey: paymentKey,
      amountSats: expectedAmountSats,
      minimumChangeSats: maximumChange - meltQuote.feeReserve,
      createdAtMs: _clock().millisecondsSinceEpoch,
      comment: comment,
    );
    final pendingState = state.copyWith(
      pendingOperations: [...state.pendingOperations, op],
    );
    await _saveState(pendingState);

    final MeltQuote result;
    try {
      _requireActiveSession();
      result = await client.meltTokens(
        quoteId: meltQuote.quote,
        inputs: selection.selected,
        outputs: blankOutputs
            .map((output) => output.toBlindedMessage())
            .toList(),
      );
    } on CashuMintHttpException catch (error) {
      if (error.isMintRefusal && !error.isPendingMintError) {
        return _reconcileMelt(pendingState, op, explicitRefusal: true);
      }
      return _meltOutcome(
        op,
        PaymentOutcome.unknown,
        eventId: zapRequestEventId,
      );
    }
    return _reconcileMelt(
      pendingState,
      op,
      quote: result,
      eventId: zapRequestEventId,
    );
  }

  PendingMintOperation? _findPendingMelt(WalletLocalState state, String key) =>
      state.pendingOperations
          .where(
            (op) =>
                op.kind == PendingOperationKind.melt && op.targetLockKey == key,
          )
          .firstOrNull;

  ZapPaymentResult _meltOutcome(
    PendingMintOperation op,
    PaymentOutcome outcome, {
    String? eventId,
  }) => ZapPaymentResult(
    outcome: outcome,
    amountSats: op.amountSats,
    rail: ZapRail.lightningMelt,
    eventId: eventId,
  );

  Future<ZapPaymentResult> _reconcileMelt(
    WalletLocalState state,
    PendingMintOperation op, {
    MeltQuote? quote,
    bool explicitRefusal = false,
    String? eventId,
  }) async {
    final client = _mintClientFor(op.mintUrl);
    try {
      final status = quote ?? await client.checkMeltQuote(op.quoteId!);
      if (status.quote != op.quoteId ||
          status.amount != op.amountSats ||
          (status.unit != null && status.unit != op.unit)) {
        return _meltOutcome(op, PaymentOutcome.unknown, eventId: eventId);
      }
      if (status.state == MeltQuoteState.pending) {
        return _meltOutcome(op, PaymentOutcome.pending, eventId: eventId);
      }
      if (status.state == MeltQuoteState.unpaid) {
        if (await _inputsAreUnspent(client, op.inputSecrets)) {
          final now = _clock().millisecondsSinceEpoch;
          final firstUnpaid = op.firstEmptyRestoreAtMs;
          if (explicitRefusal ||
              (firstUnpaid != null &&
                  now - firstUnpaid >=
                      _config.emptyRestoreGrace.inMilliseconds)) {
            await _saveState(_removePendingOp(state, op.id));
            return _meltOutcome(op, PaymentOutcome.failed, eventId: eventId);
          }
          if (firstUnpaid == null) {
            await _saveState(
              _replacePendingOp(
                state,
                op.copyWith(firstEmptyRestoreAtMs: now),
              ),
            );
          }
        }
        return _meltOutcome(op, PaymentOutcome.unknown, eventId: eventId);
      }
      if (status.state != MeltQuoteState.paid) {
        return _meltOutcome(op, PaymentOutcome.unknown, eventId: eventId);
      }

      var signatures = status.change;
      var outputs = op.outputs.take(signatures.length).toList();
      if (signatures.isEmpty && op.outputs.isNotEmpty && quote == null) {
        final restored = await client.restore(
          op.outputs.map((output) => output.toBlindedMessage()).toList(),
        );
        final byBlindedPoint = {
          for (final output in op.outputs) output.b_.toLowerCase(): output,
        };
        outputs = [
          for (final message in restored.outputs)
            ?byBlindedPoint[message.b_.toLowerCase()],
        ];
        if (outputs.toSet().length != restored.outputs.length) {
          return _meltOutcome(op, PaymentOutcome.unknown, eventId: eventId);
        }
        signatures = restored.signatures;
      }
      final keysets = await _ensureKeysetsLoaded(
        op.mintUrl,
        signatures.map((sig) => sig.id).toSet().toList(),
      );
      final change = unblindPendingOutputs(
        pendingOutputs: outputs,
        signatures: signatures,
        keysetsById: keysets,
      );
      final returnedAmount = change.fold<int>(
        0,
        (sum, proof) => sum + proof.amount,
      );
      if (returnedAmount < op.minimumChangeSats) {
        return _meltOutcome(op, PaymentOutcome.unknown, eventId: eventId);
      }
      final inputAmount =
          (state.proofsByBucket[WalletLocalState.bucketKey(
                    op.mintUrl,
                    op.unit,
                  )] ??
                  const <CashuProof>[])
              .where((p) => op.inputSecrets.contains(p.secret))
              .fold<int>(0, (sum, p) => sum + p.amount);
      final withConfirmation = _rememberPaidZap(state, op);
      await _commitProofMutation(
        state: withConfirmation,
        mintUrl: op.mintUrl,
        unit: op.unit,
        addedProofs: change,
        removedSecrets: op.inputSecrets,
        completedOperationId: op.id,
        pendingHistory: PendingHistoryEntry(
          id: randomHex(12),
          bucketKey: WalletLocalState.bucketKey(op.mintUrl, op.unit),
          direction: WalletHistoryDirection.outgoing,
          amount: op.amountSats,
          unit: op.unit,
          mintUrl: op.mintUrl,
          memo: op.comment,
        ),
      );
      return ZapPaymentResult(
        outcome: PaymentOutcome.paid,
        amountSats: op.amountSats,
        rail: ZapRail.lightningMelt,
        eventId: eventId,
        paymentPreimage: status.paymentPreimage,
        confirmationId:
            withConfirmation.unacknowledgedZaps[op.targetLockKey]?.id,
        feeSats: (inputAmount - op.amountSats - returnedAmount).clamp(
          0,
          inputAmount,
        ),
      );
    } on Exception {
      // The mint may already have spent the inputs. Recovery owns this WAL
      // entry until it can verify the outcome and put any change back.
      return _meltOutcome(op, PaymentOutcome.unknown, eventId: eventId);
    }
  }

  Future<bool> _inputsAreUnspent(
    CashuMintClient client,
    List<String> inputSecrets,
  ) => _inputsHaveSpendState(client, inputSecrets, ProofSpendState.unspent);

  Future<bool> _inputsHaveSpendState(
    CashuMintClient client,
    Iterable<String> inputSecrets,
    ProofSpendState expected,
  ) async {
    if (inputSecrets.isEmpty) return false;
    final ys = inputSecrets.map(computeProofYHex).toSet();
    final states = await client.checkProofStates(ys.toList());
    final matched = {
      for (final proof in states)
        if (proof.state == expected) proof.y.toLowerCase(),
    };
    return states.length == ys.length &&
        ys.length == matched.length &&
        ys.containsAll(matched);
  }

  /// Recovers all unsettled WAL operations via NUT-09, including stranded
  /// Lightning-address quote claims independent of the server list.
  Future<WalletLocalState> _reconcilePendingOperations(
    WalletLocalState state,
  ) async {
    if (state.pendingOperations.isEmpty) return state;
    var current = state;
    final ops = List<PendingMintOperation>.from(current.pendingOperations);
    final start = _recoveryOffset % ops.length;
    _recoveryOffset = (_recoveryOffset + 1) % ops.length;
    final ordered = <PendingMintOperation>[
      ...ops.sublist(start),
      ...ops.sublist(0, start),
    ];
    final unreachableCounts = <String, int>{};

    // Group stranded Lightning-address claims by (mintUrl, quoteId) so we ask
    // the mint about the quote FIRST and restore ALL records for it SECOND.
    final processedStrandedQuotes = <String>{};

    for (final op in ordered) {
      if ((unreachableCounts[op.mintUrl] ?? 0) >=
          _config.maxUnreachableFailuresPerMint) {
        continue;
      }

      if (op.kind == PendingOperationKind.melt) {
        await _reconcileMelt(current, op);
        current = await _loadState();
        continue;
      }

      if (op.kind == PendingOperationKind.lightningAddressClaim &&
          op.quoteId != null) {
        final key = '${op.mintUrl}|${op.quoteId}';
        if (!processedStrandedQuotes.add(key)) continue;
        final res = await _reconcileStrandedQuote(
          current,
          op.mintUrl,
          op.quoteId!,
          unreachableCounts,
        );
        current = res;
        continue;
      }

      if (op.kind == PendingOperationKind.nutzapLock &&
          (op.signedNutzapEventJson != null || op.lockedProofs.isNotEmpty)) {
        await _settleBlockingNutzap(op);
        current = await _loadState();
        continue;
      }

      try {
        final result = await _attemptRestoreOperation(current, op);
        current = result.state;
      } on CashuMintHttpException catch (error) {
        if (error.isUnreachable) {
          unreachableCounts[op.mintUrl] =
              (unreachableCounts[op.mintUrl] ?? 0) + 1;
        }
      }
    }
    return current;
  }

  Future<WalletLocalState> _reconcileStrandedQuote(
    WalletLocalState state,
    String mintUrl,
    String quoteId,
    Map<String, int> unreachableCounts,
  ) async {
    var current = state;
    final MintQuote quote;
    try {
      quote = await _mintClientFor(mintUrl).checkMintQuote(quoteId);
    } on CashuMintHttpException catch (error) {
      if (error.isUnreachable) {
        unreachableCounts[mintUrl] = (unreachableCounts[mintUrl] ?? 0) + 1;
      }
      return current;
    }

    final opsForQuote = current.pendingOperations
        .where(
          (op) =>
              op.kind == PendingOperationKind.lightningAddressClaim &&
              op.mintUrl == mintUrl &&
              op.quoteId == quoteId,
        )
        .toList();
    if (opsForQuote.isEmpty) return current;

    final nowMs = _clock().millisecondsSinceEpoch;
    for (final op in opsForQuote) {
      final pastGrace =
          op.firstEmptyRestoreAtMs != null &&
          nowMs - op.firstEmptyRestoreAtMs! >=
              _config.emptyRestoreGrace.inMilliseconds;
      if (quote.state == MintQuoteState.paid && pastGrace) {
        continue;
      }
      try {
        final restored = await _attemptRestoreOperation(
          current,
          op,
          keepAfterGrace: true,
        );
        current = restored.state;
        if (restored.recoveredAmount > 0) return current;
      } on CashuMintHttpException catch (error) {
        if (error.isUnreachable) {
          unreachableCounts[mintUrl] = (unreachableCounts[mintUrl] ?? 0) + 1;
        }
      }
    }

    // ISSUED only confirms that the mint signed the quote's outputs. Keep
    // their blinding data until restore returns them.
    return current;
  }

  /// Sends ALL outputs of [op] in a SINGLE `POST /v1/restore` call.
  Future<({WalletLocalState state, int recoveredAmount})>
  _attemptRestoreOperation(
    WalletLocalState state,
    PendingMintOperation op, {
    bool keepAfterGrace = false,
  }) async {
    final messages = op.outputs.map((o) => o.toBlindedMessage()).toList();
    final restored = await _mintClientFor(op.mintUrl).restore(messages);
    final nowMs = _clock().millisecondsSinceEpoch;

    if (restored.isEmpty) {
      if (op.firstEmptyRestoreAtMs == null) {
        final stamped = op.copyWith(firstEmptyRestoreAtMs: nowMs);
        final next = _replacePendingOp(state, stamped);
        await _saveState(next);
        return (state: next, recoveredAmount: 0);
      }
      final elapsed = nowMs - op.firstEmptyRestoreAtMs!;
      if (!keepAfterGrace &&
          op.kind != PendingOperationKind.deposit &&
          op.kind != PendingOperationKind.lightningAddressClaim &&
          elapsed >= _config.emptyRestoreGrace.inMilliseconds &&
          await _inputsAreUnspent(
            _mintClientFor(op.mintUrl),
            op.inputSecrets,
          )) {
        final next = _removePendingOp(state, op.id);
        await _saveState(next);
        return (state: next, recoveredAmount: 0);
      }
      return (state: state, recoveredAmount: 0);
    }

    // Do not act on a partial restore answer (all outputs of a swap/mint must
    // be matched).
    if (restored.signatures.length != op.outputs.length) {
      return (state: state, recoveredAmount: 0);
    }

    // Load keys for the exact keysets used in the original outputs (works even
    // after keyset rotation).
    final neededKeysetIds = restored.signatures
        .map((s) => s.id.toLowerCase())
        .toSet()
        .toList();
    final keysetsById = await _ensureKeysetsLoaded(op.mintUrl, neededKeysetIds);

    final byBPrime = <String, PendingBlindedOutput>{
      for (final out in op.outputs) out.b_.toLowerCase(): out,
    };
    final orderedOutputs = <PendingBlindedOutput>[];
    for (final msg in restored.outputs) {
      final matched = byBPrime[msg.b_.toLowerCase()];
      if (matched == null) {
        return (state: state, recoveredAmount: 0);
      }
      orderedOutputs.add(matched);
    }

    if (orderedOutputs.toSet().length != op.outputs.length) {
      return (state: state, recoveredAmount: 0);
    }
    final rebuilt = unblindPendingOutputs(
      pendingOutputs: orderedOutputs,
      signatures: restored.signatures,
      keysetsById: keysetsById,
    );

    if (op.kind == PendingOperationKind.nutzapLock) {
      final locked = <CashuProof>[];
      final change = <CashuProof>[];
      for (var i = 0; i < rebuilt.length; i++) {
        if (orderedOutputs[i].isRecipientLocked) {
          locked.add(rebuilt[i]);
        } else {
          change.add(rebuilt[i]);
        }
      }
      // Check locked proofs' state before announcing: if already SPENT, the
      // recipient already claimed them.
      final ys = locked.map((p) => computeProofYHex(p.secret)).toList();
      final states = await _mintClientFor(op.mintUrl).checkProofStates(ys);
      final allSpent =
          states.isNotEmpty &&
          states.every((s) => s.state == ProofSpendState.spent);

      final updatedState = await _commitProofMutation(
        state: allSpent
            ? _rememberPaidZap(_removePendingOp(state, op.id), op)
            : _replacePendingOp(state, op.copyWith(lockedProofs: locked)),
        mintUrl: op.mintUrl,
        unit: op.unit,
        addedProofs: change,
        removedSecrets: op.inputSecrets,
      );
      return (
        state: updatedState,
        recoveredAmount: locked.fold<int>(0, (s, p) => s + p.amount),
      );
    }

    // Deposit, Lightning-address claim, swap, or nutzap collection: atomically
    // remove spent inputs and add restored outputs in one write.
    final total = rebuilt.fold<int>(0, (s, p) => s + p.amount);
    final redeemedNutzapId = op.nutzapEventId;
    final nextState = await _commitProofMutation(
      state: redeemedNutzapId == null
          ? state
          : state.copyWith(
              processedNutzapIds: {
                ...state.processedNutzapIds,
                redeemedNutzapId,
              },
            ),
      mintUrl: op.mintUrl,
      unit: op.unit,
      addedProofs: rebuilt,
      removedSecrets: op.inputSecrets,
      completedOperationId: op.id,
      clearQuoteId: op.quoteId,
    );
    return (state: nextState, recoveredAmount: total);
  }

  /// Drops proofs confirmed `SPENT` at each mint via NUT-07 `/v1/checkstate`.
  Future<WalletLocalState> _reconcileProofStates(WalletLocalState state) async {
    var current = state;
    for (final entry in state.proofsByBucket.entries.toList()) {
      final parts = entry.key.split('|');
      if (parts.length != 2 || entry.value.isEmpty) continue;
      final mintUrl = parts[0];
      final unit = parts[1];
      final ys = entry.value.map((p) => computeProofYHex(p.secret)).toList();
      final List<ProofStateCheck> states;
      try {
        states = await _mintClientFor(mintUrl).checkProofStates(ys);
      } on CashuException {
        continue;
      }
      final spentYs = <String>{
        for (final check in states)
          if (check.state == ProofSpendState.spent) check.y,
      };
      if (spentYs.isEmpty) continue;
      final spentSecrets = <String>[
        for (var i = 0; i < entry.value.length; i++)
          if (spentYs.contains(ys[i])) entry.value[i].secret,
      ];
      if (spentSecrets.isNotEmpty) {
        current = await _commitProofMutation(
          state: current,
          mintUrl: mintUrl,
          unit: unit,
          addedProofs: const <CashuProof>[],
          removedSecrets: spentSecrets,
        );
      }
    }
    return current;
  }

  /// Fetches and merges remote NIP-60 kind `7375` token events using the
  /// decrypt-once immutable event-ID cache and `del` superseding logic.
  Future<WalletLocalState> _syncRemoteTokenEvents(
    WalletLocalState state,
  ) async {
    final result = await _nostrClient.readEvents(
      <Filter>[
        Filter(
          kinds: const <int>[WalletKind.walletToken],
          authors: <String>[_accountPubkey],
        ),
      ],
      useCache: false,
    );
    if (result.events.isEmpty) return state;

    final cache = Map<String, CachedTokenEvent>.from(state.decryptedTokenCache);
    final deletedIds = <String>{};
    final validEvents = <CachedTokenEvent>[];

    for (final event in result.events) {
      if (event.kind != WalletKind.walletToken ||
          event.pubkey != _accountPubkey) {
        continue;
      }
      if (!event.isValid || !(event.hasVerifiedSignature || event.isSigned)) {
        continue;
      }
      var cached = cache[event.id];
      if (cached == null) {
        try {
          final plaintext = await _signer.nip44Decrypt(
            _accountPubkey,
            event.content,
          );
          if (plaintext == null) continue;
          final payload = decodeWalletTokenPlaintext(
            plaintext,
            allowInsecureLocalhost: _config.allowInsecureLocalhost,
          );
          cached = CachedTokenEvent(
            eventId: event.id,
            createdAt: event.createdAt,
            mintUrl: payload.mintUrl,
            unit: payload.unit,
            proofs: payload.proofs,
            deletedEventIds: payload.deletedEventIds,
          );
          cache[event.id] = cached;
        } on Object {
          continue;
        }
      }
      deletedIds.addAll(cached.deletedEventIds);
      validEvents.add(cached);
    }

    final liveByBucket = <String, List<String>>{
      for (final entry in state.liveTokenEventIds.entries)
        entry.key: [
          for (final id in entry.value)
            if (!deletedIds.contains(id)) id,
        ],
    };
    final buckets = Map<String, List<CashuProof>>.from(state.proofsByBucket);

    for (final ev in validEvents) {
      if (deletedIds.contains(ev.eventId)) continue;
      final key = WalletLocalState.bucketKey(ev.mintUrl, ev.unit);
      final ids = liveByBucket.putIfAbsent(key, () => <String>[]);
      if (!ids.contains(ev.eventId)) ids.add(ev.eventId);
      final merged = deduplicateProofsBySecret(<CashuProof>[
        ...(buckets[key] ?? const <CashuProof>[]),
        ...ev.proofs,
      ]);
      buckets[key] = merged;
    }

    final next = state.copyWith(
      proofsByBucket: buckets,
      liveTokenEventIds: liveByBucket,
      decryptedTokenCache: cache,
    );
    await _saveState(next);
    return next;
  }

  @override
  Future<void> retractReceiveEndpoints({
    bool allowInteractiveSigner = false,
    bool Function()? canUseInteractiveSigner,
    bool Function()? isRetractionActive,
    bool Function()? isLightningAddressRetracted,
    void Function()? onLightningAddressRetracted,
  }) => _enqueue(() async {
    bool canRetract() => isEnabled && (isRetractionActive?.call() ?? true);
    if (!canRetract()) {
      throw const CashuException(
        'Wallet receive endpoint retraction incomplete',
      );
    }

    Future<Event?> signForRetraction(Event event) async {
      if (!canRetract()) return null;
      final interactiveAllowed =
          allowInteractiveSigner && (canUseInteractiveSigner?.call() ?? true);
      final Event? signed;
      if (interactiveAllowed) {
        signed = await _signer.signEvent(event);
      } else {
        final nonInteractive = _signRetractionEvent;
        signed = await (nonInteractive != null
            ? nonInteractive(event)
            : _signer.signEvent(event));
      }
      if (!canRetract()) return null;
      return signed;
    }

    WalletLocalState? state;
    try {
      state = await _loadState();
    } on Object {
      // An unreadable wallet cannot supply cached event IDs, but the public
      // endpoints still need to be retracted.
    }
    if (!canRetract()) {
      throw const CashuException(
        'Wallet receive endpoint retraction incomplete',
      );
    }
    final api = _lightningAddressClient;
    var lightningRetracted =
        api == null || (isLightningAddressRetracted?.call() ?? false);
    if (api != null && !lightningRetracted) {
      try {
        lightningRetracted = await api.deleteWallet(sign: signForRetraction);
      } on Object {
        // A Lightning outage must not prevent the NIP-61 attempt below.
      }
      if (lightningRetracted) {
        onLightningAddressRetracted?.call();
      }
    }
    if (!canRetract()) {
      throw const CashuException(
        'Wallet receive endpoint retraction incomplete',
      );
    }

    // Retract any published NIP-61 kind 10019 receive info via NIP-09 deletion.
    // Include the current and cached event IDs (`e`) and the replaceable
    // coordinate (`a`: `10019:<pubkey>:`) so relays that support coordinate
    // deletion can also drop copies missed by our read. Publish unless relays
    // confirmed absence and the readable local wallet has no cached event ID.
    final existingIds = <String>{};
    var confirmedAbsent = false;
    try {
      final current = await _nostrClient.readCurrentVersion(
        kind: WalletKind.nutzapInfo,
        pubkey: _accountPubkey,
      );
      if (current is CurrentVersionFound) {
        existingIds.add(current.event.id);
      } else if (current is CurrentVersionAbsent) {
        confirmedAbsent = true;
      }
    } on Object {
      // Relay read threw — still publish coordinate deletion below.
    }
    final localEvent = _tryParseEventJson(state?.localNutzapInfoEventJson);
    if (localEvent != null && localEvent.id.isNotEmpty) {
      existingIds.add(localEvent.id);
    }
    var nutzapRetracted =
        existingIds.isEmpty && confirmedAbsent && state != null;
    var cutoffPersisted = true;
    if (!nutzapRetracted) {
      try {
        final deleteTags = <List<String>>[
          for (final id in existingIds) <String>['e', id],
          <String>['a', '${WalletKind.nutzapInfo}:$_accountPubkey:'],
          const <String>['k', '10019'],
        ];
        final signedDelete = await _signWalletEvent(
          Event(
            _accountPubkey,
            WalletKind.deletion,
            deleteTags,
            'retract nutzap receive info',
            createdAt: _clock().millisecondsSinceEpoch ~/ 1000,
          ),
          sign: signForRetraction,
        );
        // Implicit publishing omits relays that were already disconnected,
        // which can make a partial retraction appear complete.
        final targets = _nostrClient.writableRelays;
        if (signedDelete != null && targets.isNotEmpty && canRetract()) {
          _recordPendingNutzapRetractionAt(signedDelete.createdAt);
          if (state != null &&
              (state.walletPrivkeyHex != null || localEvent != null)) {
            // A relay can apply the deletion even if its acknowledgement
            // never arrives. Persist the cutoff before sending the request.
            state = state.copyWith(
              nutzapRetractionAt: math.max(
                state.nutzapRetractionAt ?? 0,
                signedDelete.createdAt,
              ),
            );
            try {
              await _saveState(state);
            } on Object {
              // Remove the public endpoint even if the cutoff cannot yet be
              // saved locally. Retry the write once the publish settles.
              cutoffPersisted = false;
            }
          }
          final outcome = await _publishWalletEvent(
            signedDelete,
            targetRelays: targets,
            canPublish: canRetract,
          );
          nutzapRetracted = outcome.acceptedByAll;
        }
      } on Object {
        // Keep the cached ID for a retry if publishing could not finish.
      }
    }

    if (canRetract() &&
        state != null &&
        (!cutoffPersisted ||
            (nutzapRetracted && state.localNutzapInfoEventJson != null) ||
            (lightningRetracted && state.lightningAddress != null))) {
      await _saveState(
        state.copyWith(
          clearLocalNutzapInfo: nutzapRetracted,
          clearLightningAddress: lightningRetracted,
        ),
      );
    }
    if (!lightningRetracted || !nutzapRetracted) {
      throw const CashuException(
        'Wallet receive endpoint retraction incomplete',
      );
    }
  });

  @override
  Future<int> claimNutzapEvent(Event nutzapEvent) => _enqueue(() async {
    final state = await _loadState();
    final claimKeys = state.allClaimPrivkeys;
    if (claimKeys.isEmpty) return 0;
    if (state.processedNutzapIds.contains(nutzapEvent.id)) return 0;
    final outcome = await _claimSingleNutzap(
      state: state,
      event: nutzapEvent,
      claimKeys: claimKeys,
      configuredMints: state.mints.toSet(),
      unreachableCounts: <String, int>{},
      allowUnconfiguredMint: true,
      skipBlockedSender: false,
    );
    return outcome.claimedAmount;
  });

  /// Queries incoming NIP-61 kind `9321` nutzaps by `#p` only, filters by
  /// normalized mint client-side, skips blocked senders, records structurally
  /// unclaimable events so they never crowd out older valid nutzaps, verifies
  /// P2PK + DLEQ, swaps into fresh proofs with WAL recovery, and queues `7376`
  /// redemption history with settled token references.
  Future<WalletLocalState> _collectIncomingNutzaps(
    WalletLocalState state,
  ) async {
    final claimKeys = state.allClaimPrivkeys;
    if (claimKeys.isEmpty) return state;

    var current = state;
    final configuredMints = current.mints.toSet();
    final unreachableCounts = <String, int>{};

    int? until;
    for (var page = 0; page < 10; page++) {
      final result = await _nostrClient.readEvents(
        <Filter>[
          Filter(
            kinds: const <int>[WalletKind.nutzap],
            p: <String>[_accountPubkey],
            until: until,
            limit: 50,
          ),
        ],
        useCache: false,
      );
      if (result.events.isEmpty) break;

      var minCreatedAt = result.events.first.createdAt;
      var sawUnseenActionable = false;
      for (final ev in result.events) {
        if (ev.createdAt < minCreatedAt) minCreatedAt = ev.createdAt;
        if (current.processedNutzapIds.contains(ev.id) ||
            current.unredeemableNutzapIds.contains(ev.id)) {
          continue;
        }
        final outcome = await _claimSingleNutzap(
          state: current,
          event: ev,
          claimKeys: claimKeys,
          configuredMints: configuredMints,
          unreachableCounts: unreachableCounts,
          allowUnconfiguredMint: false,
          skipBlockedSender: true,
        );
        current = outcome.state;
        if (outcome.wasActionable) {
          sawUnseenActionable = true;
        }
      }

      if (result.events.length < 50) break;
      // Step strictly older when a page contained no newly actionable events so
      // bursts of already-seen, blocked, or invalid nutzaps never stall paging.
      until = sawUnseenActionable ? minCreatedAt : minCreatedAt - 1;
      if (until <= 0) break;
    }

    return current;
  }

  WalletLocalState _markUnredeemableNutzap(
    WalletLocalState state,
    String eventId,
  ) {
    if (state.unredeemableNutzapIds.contains(eventId)) return state;
    final next = <String>[...state.unredeemableNutzapIds, eventId];
    final bounded = next.length > _maxTrackedUnredeemableNutzapIds
        ? next.sublist(next.length - _maxTrackedUnredeemableNutzapIds)
        : next;
    return state.copyWith(unredeemableNutzapIds: bounded.toSet());
  }

  Future<({WalletLocalState state, int claimedAmount, bool wasActionable})>
  _claimSingleNutzap({
    required WalletLocalState state,
    required Event event,
    required List<String> claimKeys,
    required Set<String> configuredMints,
    required Map<String, int> unreachableCounts,
    required bool allowUnconfiguredMint,
    required bool skipBlockedSender,
  }) async {
    var current = state;
    final parsed = parseNutzapEvent(
      event,
      allowInsecureLocalhost: _config.allowInsecureLocalhost,
    );
    if (parsed == null ||
        parsed.unit != 'sat' ||
        parsed.recipientPubkey != _accountPubkey) {
      current = _markUnredeemableNutzap(current, event.id);
      await _saveState(current);
      return (state: current, claimedAmount: 0, wasActionable: false);
    }
    if (skipBlockedSender &&
        (_isSenderBlocked?.call(parsed.event.pubkey.toLowerCase()) ?? false)) {
      // Never auto-claim from a blocked sender so no public 7376 names them.
      // Leave unmarked so the user can still claim manually later if desired.
      return (state: current, claimedAmount: 0, wasActionable: false);
    }
    if (current.pendingOperations.any((op) => op.nutzapEventId == event.id)) {
      return (state: current, claimedAmount: 0, wasActionable: false);
    }
    if (!allowUnconfiguredMint &&
        !configuredMints.contains(parsed.normalizedMintUrl)) {
      return (state: current, claimedAmount: 0, wasActionable: false);
    }
    if ((unreachableCounts[parsed.normalizedMintUrl] ?? 0) >=
        _config.maxUnreachableFailuresPerMint) {
      return (state: current, claimedAmount: 0, wasActionable: false);
    }

    // Enforce NUT-09 restore support before claiming.
    if (!await _mintSupportsNut09(parsed.normalizedMintUrl)) {
      return (state: current, claimedAmount: 0, wasActionable: false);
    }

    final Map<String, CashuKeysetKeys> keysets;
    try {
      keysets = await _ensureKeysetsLoaded(
        parsed.normalizedMintUrl,
        parsed.proofs.map((proof) => proof.id).toSet().toList(),
      );
    } on CashuException {
      return (state: current, claimedAmount: 0, wasActionable: false);
    }
    final signedInputs = <CashuProof>[];
    var allOwnedAndValid = true;
    final seenSecrets = <String>{};
    for (final proof in parsed.proofs) {
      final key = keysets[proof.id.toLowerCase()]?.keys[proof.amount];
      if (key == null ||
          !seenSecrets.add(proof.secret) ||
          !verifyDleqOnProof(proof: proof, mintPublicKeyHex: key)) {
        allOwnedAndValid = false;
        break;
      }
      final matchingPriv = _findMatchingClaimPrivkey(proof, claimKeys);
      if (matchingPriv == null) {
        allOwnedAndValid = false;
        break;
      }
      try {
        signedInputs.add(signP2pkProof(proof, matchingPriv));
      } on CashuP2pkException {
        allOwnedAndValid = false;
        break;
      }
    }
    if (!allOwnedAndValid || signedInputs.isEmpty) {
      current = _markUnredeemableNutzap(current, event.id);
      await _saveState(current);
      return (state: current, claimedAmount: 0, wasActionable: false);
    }

    final feeMap = await _ensureKeysetFees(parsed.normalizedMintUrl);
    final fee = computeInputFee(signedInputs, feeMap);
    final netAmount = parsed.totalAmount - fee;
    if (netAmount <= 0) {
      current = _markUnredeemableNutzap(current, event.id);
      await _saveState(current);
      return (state: current, claimedAmount: 0, wasActionable: false);
    }

    final keyset = await _getActiveSatKeyset(parsed.normalizedMintUrl);
    final blinded = createBlindedOutputs(
      amounts: splitAmountIntoPowersOfTwo(netAmount),
      keysetId: keyset.id,
    );
    final op = PendingMintOperation(
      id: randomHex(16),
      kind: PendingOperationKind.nutzapCollect,
      mintUrl: parsed.normalizedMintUrl,
      unit: 'sat',
      outputs: blinded.pending,
      inputSecrets: signedInputs.map((proof) => proof.secret).toList(),
      createdAtMs: _clock().millisecondsSinceEpoch,
      nutzapEventId: parsed.event.id,
      amountSats: netAmount,
    );
    current = current.copyWith(
      pendingOperations: <PendingMintOperation>[
        ...current.pendingOperations,
        op,
      ],
    );
    await _saveState(current);

    try {
      _requireActiveSession();
      final sigs = await _mintClientFor(parsed.normalizedMintUrl).swap(
        inputs: signedInputs,
        outputs: blinded.messages,
      );
      final keysetsById = await _ensureKeysetsLoaded(
        parsed.normalizedMintUrl,
        <String>[keyset.id],
      );
      final freshProofs = unblindPendingOutputs(
        pendingOutputs: blinded.pending,
        signatures: sigs,
        keysetsById: keysetsById,
      );
      final processed = <String>{
        ...current.processedNutzapIds,
        parsed.event.id,
      };
      final senderReadRelays = await _readNip65ReadRelaysFor(
        parsed.event.pubkey,
      );
      current = await _commitProofMutation(
        state: current.copyWith(processedNutzapIds: processed),
        mintUrl: parsed.normalizedMintUrl,
        unit: 'sat',
        addedProofs: freshProofs,
        removedSecrets: const <String>[],
        completedOperationId: op.id,
        pendingHistory: PendingHistoryEntry(
          id: randomHex(12),
          bucketKey: WalletLocalState.bucketKey(
            parsed.normalizedMintUrl,
            'sat',
          ),
          direction: WalletHistoryDirection.incoming,
          amount: netAmount,
          unit: 'sat',
          mintUrl: parsed.normalizedMintUrl,
          memo: parsed.event.content,
          unencryptedTags: buildRedeemedHistoryTags(
            nutzapEventId: parsed.event.id,
            relayUrl: _config.primaryRelayUrl,
            senderPubkey: parsed.event.pubkey,
          ),
          extraRelays: senderReadRelays,
        ),
      );
      return (state: current, claimedAmount: netAmount, wasActionable: true);
    } on CashuMintHttpException catch (error) {
      if (error.isUnreachable) {
        unreachableCounts[parsed.normalizedMintUrl] =
            (unreachableCounts[parsed.normalizedMintUrl] ?? 0) + 1;
      } else if (error.isMintRefusal && !error.isPendingMintError) {
        final restored = await _attemptRestoreOperation(current, op);
        current = restored.state;
        if (restored.recoveredAmount == 0 &&
            error.mintErrorCode == CashuMintErrorCode.proofsAlreadySpent) {
          // The mint refused this new swap because another transaction
          // has already spent these incoming proofs.
          current = _markUnredeemableNutzap(
            _removePendingOp(current, op.id),
            parsed.event.id,
          );
          await _saveState(current);
        }
      }
      return (state: current, claimedAmount: 0, wasActionable: true);
    }
  }

  /// Registers `(mintUrl, walletPubkeyXOnly)` and collects paid/expired D14
  /// Lightning-address quotes from `divine-name-server`.
  Future<WalletLocalState> _syncLightningAddress(WalletLocalState state) async {
    final api = _lightningAddressClient;
    final activePriv = state.walletPrivkeyHex;
    if (api == null || activePriv == null || state.mints.isEmpty) return state;

    var current = state;
    final activeXOnly = bip340.getPublicKey(activePriv).toLowerCase();

    // Step 1: Register or repair registration if missing or mismatched.
    final existing = await api.getWallet();
    if (existing == null ||
        existing.walletPubkeyXOnly != activeXOnly ||
        !current.mints.contains(existing.mintUrl)) {
      for (final mint in current.mints) {
        final put = await api.putWallet(
          mintUrl: mint,
          walletPubkeyXOnly: activeXOnly,
        );
        if (put.status == LightningWalletPutStatus.ok) {
          current = current.copyWith(
            lightningAddress: put.registration?.lightningAddress,
            clearLightningAddress: put.registration?.lightningAddress == null,
          );
          await _saveState(current);
          break;
        }
        if (put.status == LightningWalletPutStatus.mintNotAllowed) {
          continue;
        }
        // 409 no_active_username or 503 or other refusal stops registration.
        break;
      }
    } else if (existing.lightningAddress != current.lightningAddress) {
      current = current.copyWith(
        lightningAddress: existing.lightningAddress,
        clearLightningAddress: existing.lightningAddress == null,
      );
      await _saveState(current);
    }

    // Build lookup map of held claim private keys by x-only pubkey.
    final keyByXOnly = <String, String>{
      for (final priv in current.allClaimPrivkeys)
        bip340.getPublicKey(priv).toLowerCase(): priv,
    };
    final configuredMints = current.mints.toSet();
    final unreachableCounts = <String, int>{};
    final nowSec = _clock().millisecondsSinceEpoch ~/ 1000;

    // Step 2: Paginate up to 5 pages (1,000 quotes), advancing cursor only
    // after each page (including reports) completes cleanly.
    String? cursor;
    for (var pageIndex = 0; pageIndex < kMaxLightningQuotePages; pageIndex++) {
      final page = await api.getQuotesPage(cursor: cursor);
      if (page == null || page.quotes.isEmpty) break;

      final toReport = <({String mintUrl, String quoteId})>[];
      for (final row in page.quotes) {
        // Treat each server row as untrusted data: never add unknown mints or
        // sign for keys this wallet does not hold.
        if (!configuredMints.contains(row.mintUrl)) continue;
        final claimPriv = keyByXOnly[row.walletPubkeyXOnly];
        if (claimPriv == null) continue;
        if ((unreachableCounts[row.mintUrl] ?? 0) >=
            _config.maxUnreachableFailuresPerMint) {
          continue;
        }
        if (!await _mintSupportsNut09(row.mintUrl)) continue;

        final MintQuote mintQuote;
        try {
          mintQuote = await _mintClientFor(row.mintUrl).checkMintQuote(
            row.quoteId,
          );
        } on CashuMintHttpException catch (error) {
          if (error.isUnreachable) {
            unreachableCounts[row.mintUrl] =
                (unreachableCounts[row.mintUrl] ?? 0) + 1;
          }
          continue;
        }

        // Sign ONLY if the mint's own answer says the quote is locked to this
        // key (`02` + x-only).
        final expectedLock = '02${row.walletPubkeyXOnly}';
        if (mintQuote.pubkey == null ||
            mintQuote.pubkey!.toLowerCase() != expectedLock) {
          continue;
        }

        if (mintQuote.state == MintQuoteState.issued) {
          // Settle any recorded WAL request before reporting.
          current = await _reconcileStrandedQuote(
            current,
            row.mintUrl,
            row.quoteId,
            unreachableCounts,
          );
          final stillHasPending = current.pendingOperations.any(
            (op) =>
                op.kind == PendingOperationKind.lightningAddressClaim &&
                op.mintUrl == row.mintUrl &&
                op.quoteId == row.quoteId,
          );
          if (!stillHasPending) {
            toReport.add((mintUrl: row.mintUrl, quoteId: row.quoteId));
          }
          continue;
        }

        if (mintQuote.state == MintQuoteState.unpaid) {
          // Only report dead unpaid quotes when `expires_at` is readable AND
          // now is > 1 hour past `max(row.expiresAt, mintQuote.expiry)`.
          if (row.expiresAt != null) {
            final latestExpiry =
                mintQuote.expiry != null && mintQuote.expiry! > row.expiresAt!
                ? mintQuote.expiry!
                : row.expiresAt!;
            if (nowSec >
                latestExpiry + _config.unpaidQuoteExpiryGrace.inSeconds) {
              toReport.add((mintUrl: row.mintUrl, quoteId: row.quoteId));
            }
          }
          continue;
        }

        if (mintQuote.state == MintQuoteState.paid) {
          // Take amount strictly from the mint's own answer.
          final amountSats = mintQuote.claimableAmount;
          if (amountSats == null || amountSats <= 0) continue;

          // Check whether an earlier in-grace WAL attempt already exists.
          final nowMs = _clock().millisecondsSinceEpoch;
          final blocking = current.pendingOperations.any(
            (op) =>
                op.kind == PendingOperationKind.lightningAddressClaim &&
                op.mintUrl == row.mintUrl &&
                op.quoteId == row.quoteId &&
                (op.firstEmptyRestoreAtMs == null ||
                    nowMs - op.firstEmptyRestoreAtMs! <
                        _config.emptyRestoreGrace.inMilliseconds),
          );
          if (blocking) continue;

          try {
            await _mintQuoteWithWal(
              state: current,
              mintUrl: row.mintUrl,
              quoteId: row.quoteId,
              amountSats: amountSats,
              kind: PendingOperationKind.lightningAddressClaim,
              nut20PrivkeyHex: claimPriv,
              expectedLockPubkey: expectedLock,
            );
            current = await _loadState();
            toReport.add((mintUrl: row.mintUrl, quoteId: row.quoteId));
          } on CashuMintHttpException catch (error) {
            // The mint call may have failed after saving the WAL record.
            // Start the next quote from that durable state.
            current = await _loadState();
            if (error.isUnreachable) {
              unreachableCounts[row.mintUrl] =
                  (unreachableCounts[row.mintUrl] ?? 0) + 1;
            }
          }
        }
      }

      if (toReport.isNotEmpty) {
        final reported = await api.markQuotesCollected(toReport);
        if (!reported) break;
      }
      if (page.nextCursor == null) break;
      cursor = page.nextCursor;
    }

    return current;
  }

  @override
  Future<List<WalletHistoryEntry>> fetchHistory({int limit = 50}) => _enqueue(
    () async {
      final result = await _nostrClient.readEvents(
        <Filter>[
          Filter(
            kinds: const <int>[WalletKind.walletHistory],
            authors: <String>[_accountPubkey],
            limit: limit,
          ),
        ],
        useCache: false,
      );
      final entries = <WalletHistoryEntry>[];
      for (final event in result.events) {
        if (event.kind != WalletKind.walletHistory) continue;
        if (!event.isValid || !(event.hasVerifiedSignature || event.isSigned)) {
          continue;
        }
        try {
          final plaintext = await _signer.nip44Decrypt(
            _accountPubkey,
            event.content,
          );
          if (plaintext == null) continue;
          final entry = decodeWalletHistoryEvent(
            event: event,
            decryptedPlaintext: plaintext,
          );
          if (entry != null) entries.add(entry);
        } on Object {
          continue;
        }
      }
      entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return List<WalletHistoryEntry>.unmodifiable(entries);
    },
  );

  @override
  Future<void> clearLocalState() => _enqueue(() async {
    _state = WalletLocalState.empty(_accountPubkey);
    _keysetKeysCache.clear();
    _keysetFeeCache.clear();
    await _localStore.delete(_accountPubkey);
    _emitSnapshot(_state!);
  });

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    // Let an already-sent payment settle its durable record before closing
    // clients. Queued operations that have not started fail closed.
    await _queue;
    for (final client in _mintClients.values) {
      client.close();
    }
    _mintClients.clear();
    if (_ownsLnurlClient) _lnurlClient.close();
    if (_ownsLightningAddressClient) _lightningAddressClient?.close();
    await _snapshotController.close();
  }

  /// Atomically applies proof additions/removals + WAL completion locally,
  /// then rolls over NIP-60 kind `7375` token events (chunked at 64 proofs
  /// per D10) and publishes NIP-09 kind `5` deletion for superseded events.
  Future<WalletLocalState> _commitProofMutation({
    required WalletLocalState state,
    required String mintUrl,
    required String unit,
    required List<CashuProof> addedProofs,
    required List<String> removedSecrets,
    String? completedOperationId,
    String? clearQuoteId,
    PendingHistoryEntry? pendingHistory,
  }) async {
    final key = WalletLocalState.bucketKey(mintUrl, unit);
    final removedSet = removedSecrets.toSet();
    final existing = state.proofsByBucket[key] ?? const <CashuProof>[];
    final nextProofs = deduplicateProofsBySecret(<CashuProof>[
      for (final proof in existing)
        if (!removedSet.contains(proof.secret)) proof,
      ...addedProofs,
    ]);

    final nextBuckets = Map<String, List<CashuProof>>.from(state.proofsByBucket)
      ..[key] = nextProofs;
    var nextOps = state.pendingOperations;
    if (completedOperationId != null) {
      nextOps = nextOps.where((o) => o.id != completedOperationId).toList();
    }
    if (clearQuoteId != null) {
      nextOps = nextOps
          .where(
            (o) => !(o.mintUrl == mintUrl && o.quoteId == clearQuoteId),
          )
          .toList();
    }
    var nextQuotes = state.activeDepositQuotes;
    if (clearQuoteId != null) {
      nextQuotes = nextQuotes
          .where((q) => !(q.mintUrl == mintUrl && q.quoteId == clearQuoteId))
          .toList();
    }
    final nextHistory = pendingHistory == null
        ? state.pendingHistoryEntries
        : <PendingHistoryEntry>[...state.pendingHistoryEntries, pendingHistory];

    final nextState = state.copyWith(
      proofsByBucket: nextBuckets,
      pendingOperations: nextOps,
      activeDepositQuotes: nextQuotes,
      pendingProofBackups: {...state.pendingProofBackups, key},
      pendingHistoryEntries: nextHistory,
    );
    await _saveState(nextState);
    return _syncProofBackup(nextState, key);
  }

  Future<WalletLocalState> _syncProofBackup(
    WalletLocalState state,
    String key,
  ) async {
    final parts = key.split('|');
    final proofs = state.proofsByBucket[key] ?? const <CashuProof>[];
    final priorEventIds = state.liveTokenEventIds[key] ?? const <String>[];
    final newEventIds = <String>[];
    List<String>? coveredRelays;
    try {
      if (proofs.isNotEmpty) {
        final chunks = encodeWalletTokenPlaintexts(
          WalletTokenPayload(
            mintUrl: parts[0],
            unit: parts[1],
            proofs: proofs,
            deletedEventIds: priorEventIds,
          ),
          allowInsecureLocalhost: _config.allowInsecureLocalhost,
        );
        // Only the first chunk carries the del list. Send it last, to relays
        // that accepted every other chunk, before asking them to retire it.
        for (final chunk in chunks.reversed) {
          final encrypted = await _signer.nip44Encrypt(_accountPubkey, chunk);
          if (encrypted == null) return state;
          final signed = await _signWalletEvent(
            Event(_accountPubkey, WalletKind.walletToken, const [], encrypted),
          );
          if (signed == null) return state;
          final outcome = await _publishWalletEvent(
            signed,
            targetRelays: coveredRelays,
          );
          if (!outcome.acceptedByAny) return state;
          coveredRelays = outcome.acceptedBy;
          newEventIds.add(signed.id);
        }
      }

      if (priorEventIds.isNotEmpty) {
        final deleteTags = <List<String>>[
          for (final id in priorEventIds) <String>['e', id],
          const <String>['k', '7375'],
        ];
        final signedDelete = await _signWalletEvent(
          Event(
            _accountPubkey,
            WalletKind.deletion,
            deleteTags,
            'token rollover',
          ),
        );
        if (signedDelete == null) return state;
        final outcome = await _publishWalletEvent(
          signedDelete,
          targetRelays: coveredRelays,
        );
        if (!outcome.acceptedByAny) return state;
      }

      final toFlush = state.pendingHistoryEntries
          .where((entry) => entry.bucketKey == key)
          .toList();
      final remainingHistory = state.pendingHistoryEntries
          .where((entry) => entry.bucketKey != key)
          .toList();

      final next = state.copyWith(
        liveTokenEventIds: {...state.liveTokenEventIds, key: newEventIds},
        pendingProofBackups: {...state.pendingProofBackups}..remove(key),
        pendingHistoryEntries: remainingHistory,
      );
      await _saveState(next);

      for (final entry in toFlush) {
        await _publishHistoryEntry(
          direction: entry.direction,
          amount: entry.amount,
          unit: entry.unit,
          createdEventIds: newEventIds,
          destroyedEventIds: priorEventIds,
          mintUrl: entry.mintUrl,
          memo: entry.memo,
          unencryptedTags: entry.unencryptedTags,
          extraRelays: entry.extraRelays,
        );
      }
      return next;
    } on Object {
      // The local copy is already durable. Retry the backup on refresh.
      return state;
    }
  }

  Future<void> _publishHistoryEntry({
    required WalletHistoryDirection direction,
    required int amount,
    required String unit,
    List<String> createdEventIds = const <String>[],
    List<String> destroyedEventIds = const <String>[],
    String? mintUrl,
    String? memo,
    List<List<String>> unencryptedTags = const <List<String>>[],
    List<String> extraRelays = const <String>[],
  }) async {
    try {
      final plaintext = encodeWalletHistoryPlaintext(
        direction: direction,
        amount: amount,
        unit: unit,
        createdEventIds: createdEventIds,
        destroyedEventIds: destroyedEventIds,
        mintUrl: mintUrl,
        memo: memo,
      );
      final encrypted = await _signer.nip44Encrypt(_accountPubkey, plaintext);
      if (encrypted == null) return;
      final unsigned = Event(
        _accountPubkey,
        WalletKind.walletHistory,
        unencryptedTags,
        encrypted,
      );
      final signed = await _signWalletEvent(unsigned);
      if (signed == null) return;
      final targets = extraRelays.isEmpty
          ? null
          : <String>{_config.primaryRelayUrl, ...extraRelays}.toList();
      await _publishWalletEvent(signed, targetRelays: targets);
    } on Object {
      // History backup is best-effort; never fail a settled payment on 7376.
    }
  }

  Future<bool> _mintSupportsNut09(String mintUrl) =>
      _mintSupports(mintUrl, const [9]);

  Future<bool> _mintSupports(String mintUrl, List<int> nuts) async {
    try {
      final info = await _mintClientFor(mintUrl).getInfo();
      return nuts.every(info.supportsNut);
    } on CashuException {
      return false;
    }
  }

  Future<CashuKeysetInfo> _getActiveSatKeyset(String mintUrl) async {
    final active = await _mintClientFor(mintUrl).getSupportedActiveKeysets();
    if (active.isEmpty) {
      throw CashuException(
        'Mint $mintUrl has no active supported sat keyset (00/01)',
      );
    }
    // Prefer lowest input_fee_ppk active keyset.
    final sorted = List<CashuKeysetInfo>.from(active)
      ..sort((a, b) => a.inputFeePpk.compareTo(b.inputFeePpk));
    return sorted.first;
  }

  Future<Map<String, int>> _ensureKeysetFees(String mintUrl) async {
    final cached = _keysetFeeCache[mintUrl];
    if (cached != null) return cached;
    final keysets = await _mintClientFor(mintUrl).getKeysets();
    final map = <String, int>{for (final k in keysets) k.id: k.inputFeePpk};
    _keysetFeeCache[mintUrl] = map;
    return map;
  }

  Future<Map<String, CashuKeysetKeys>> _ensureKeysetsLoaded(
    String mintUrl,
    List<String> keysetIds,
  ) async {
    final cache = _keysetKeysCache.putIfAbsent(
      mintUrl,
      () => <String, CashuKeysetKeys>{},
    );
    for (final id in keysetIds) {
      final normalized = id.toLowerCase();
      if (cache.containsKey(normalized)) continue;
      final fetched = await _mintClientFor(
        mintUrl,
      ).getKeys(keysetId: normalized);
      for (final ks in fetched) {
        cache[ks.id.toLowerCase()] = ks;
      }
    }
    return cache;
  }

  Future<List<String>> _readNip65WriteRelaysFor(String pubkey) async {
    final read = await _nostrClient.readCurrentVersion(
      kind: WalletKind.relayList,
      pubkey: pubkey.toLowerCase(),
    );
    if (read is! CurrentVersionFound) return const <String>[];
    return parseNip65Relays(read.event).writeRelays;
  }

  Future<List<String>> _readNip65ReadRelaysFor(String pubkey) async {
    final read = await _nostrClient.readCurrentVersion(
      kind: WalletKind.relayList,
      pubkey: pubkey.toLowerCase(),
    );
    if (read is! CurrentVersionFound) return const <String>[];
    return parseNip65Relays(read.event).readRelays;
  }

  String _resolveMintUrl(WalletLocalState state, String? requestedMint) {
    if (requestedMint != null && requestedMint.trim().isNotEmpty) {
      return normalizeMintUrl(
        requestedMint,
        allowInsecureLocalhost: _config.allowInsecureLocalhost,
      );
    }
    if (state.mints.isNotEmpty) return state.mints.first;
    if (_config.defaultMintUrl != null &&
        _config.defaultMintUrl!.trim().isNotEmpty) {
      return normalizeMintUrl(
        _config.defaultMintUrl!,
        allowInsecureLocalhost: _config.allowInsecureLocalhost,
      );
    }
    throw const CashuException('No mint configured on wallet');
  }

  String? _pickMintWithHighestSatBalance(WalletLocalState state) {
    String? bestMint;
    var bestBalance = 0;
    for (final entry in state.proofsByBucket.entries) {
      final parts = entry.key.split('|');
      if (parts.length != 2 || parts[1] != 'sat') continue;
      final total = deduplicateProofsBySecret(
        _bucketProofs(state, parts[0], parts[1]),
      ).fold<int>(0, (s, p) => s + p.amount);
      if (total > bestBalance) {
        bestBalance = total;
        bestMint = parts[0];
      }
    }
    return bestMint;
  }

  String _resolveSpendMintUrl(WalletLocalState state, String? requestedMint) {
    if (requestedMint == null || requestedMint.trim().isEmpty) {
      final fundedMint = _pickMintWithHighestSatBalance(state);
      if (fundedMint != null) return fundedMint;
    }
    return _resolveMintUrl(state, requestedMint);
  }

  List<CashuProof> _bucketProofs(
    WalletLocalState state,
    String mintUrl,
    String unit,
  ) {
    // Inputs of any unsettled melt, swap or Nutzap lock may already be spent
    // at the mint, so they stay out of new spends until the operation
    // settles. Nutzap collection inputs are someone else's proofs and never
    // sit in a bucket.
    final held = {
      for (final op in state.pendingOperations)
        if (op.kind != PendingOperationKind.nutzapCollect &&
            op.mintUrl == mintUrl)
          ...op.inputSecrets,
    };
    final proofs =
        state.proofsByBucket[WalletLocalState.bucketKey(mintUrl, unit)] ??
        const <CashuProof>[];
    return proofs.where((proof) => !held.contains(proof.secret)).toList();
  }

  String? _findMatchingClaimPrivkey(CashuProof proof, List<String> privkeys) {
    for (final priv in privkeys) {
      if (isProofLockedToPrivateKey(proof, priv)) {
        return priv;
      }
    }
    return null;
  }

  WalletLocalState _replacePendingOp(
    WalletLocalState state,
    PendingMintOperation updated,
  ) => state.copyWith(
    pendingOperations: state.pendingOperations
        .map((op) => op.id == updated.id ? updated : op)
        .toList(),
  );

  WalletLocalState _removePendingOp(WalletLocalState state, String opId) =>
      state.copyWith(
        pendingOperations: state.pendingOperations
            .where((op) => op.id != opId)
            .toList(),
      );

  WalletLocalState _removeDepositAndQuoteOps(
    WalletLocalState state,
    String mintUrl,
    String quoteId,
  ) => state.copyWith(
    pendingOperations: state.pendingOperations
        .where((op) => !(op.mintUrl == mintUrl && op.quoteId == quoteId))
        .toList(),
    activeDepositQuotes: state.activeDepositQuotes
        .where((q) => !(q.mintUrl == mintUrl && q.quoteId == quoteId))
        .toList(),
  );

  Event? _tryParseEventJson(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return null;
      return Event.fromJson(map);
    } on Object {
      return null;
    }
  }
}
