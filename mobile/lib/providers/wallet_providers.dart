// ABOUTME: Riverpod DI providers wiring the Cashu wallet and Zap feature.
// ABOUTME: Returns DisabledWalletRepository when !kZapWalletCompiled or minor.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/config/wallet_build_config.dart';
import 'package:openvine/features/wallet/storage/secure_wallet_local_store.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:wallet_repository/wallet_repository.dart';

/// Whether the Cashu wallet & Zap feature is active for the current session.
///
/// Compile-time gated by [kZapWalletCompiled] (default `false` on iOS/macOS
/// and Play AAB) and fail-closed gated by [protectedMinorClearanceProvider].
final walletEnabledProvider = Provider<bool>((ref) {
  if (!kZapWalletCompiled) return false;
  final authState = ref.watch(currentAuthStateProvider);
  if (authState != AuthState.authenticated) return false;
  final clearedMinor = ref.watch(protectedMinorClearanceProvider);
  if (!clearedMinor) return false;
  return ref.watch(nostrSessionProvider).isReadyForActiveClient;
});

final _closingWalletsProvider = Provider<Map<String, Future<void>>>(
  (ref) => {},
);

/// Account-scoped [WalletRepository].
///
/// Uses a compile-time `if (!kZapWalletCompiled)` branch so iOS, macOS, and
/// Play release builds tree-shake [CashuWalletRepository] and
/// [SecureWalletLocalStore] out completely.
final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  if (!kZapWalletCompiled) {
    return const DisabledWalletRepository();
  }
  final enabled = ref.watch(walletEnabledProvider);
  if (!enabled) {
    return const DisabledWalletRepository();
  }

  final session = ref.watch(nostrSessionProvider);
  final pubkey = session.pubkey;
  final nostrClient = session.client;
  if (pubkey == null || nostrClient == null) {
    return const DisabledWalletRepository();
  }

  final secureStorage = ref.watch(flutterSecureStorageProvider);
  final localStore = SecureWalletLocalStore(secureStorage: secureStorage);
  final closingWallets = ref.read(_closingWalletsProvider);

  final repository = CashuWalletRepository(
    accountPubkey: pubkey,
    signer: nostrClient.signer,
    nostrClient: nostrClient,
    localStore: localStore,
    previousSessionClosed: closingWallets[pubkey],
    isSessionActive: () =>
        ref.mounted &&
        ref.read(walletEnabledProvider) &&
        identical(ref.read(nostrSessionProvider).client, nostrClient) &&
        ref.read(authServiceProvider).currentPublicKeyHex == pubkey,
    config: CashuWalletConfig(
      defaultMintUrl: configuredZapDefaultMintUrl(),
      lightningAddressApiBaseUrl: configuredZapLightningAddressApiBaseUrl(),
      nutzapsEnabled: configuredZapNutzapsEnabled(),
    ),
  );

  // Trigger idempotent zero-setup initialization once per authenticated session
  // (Decision D3 / D3a / D13).
  unawaited(
    repository
        .ensureInitialized()
        .then((result) {
          if (result.isReady) {
            return repository.refresh();
          }
          return result.snapshot;
        })
        .catchError((Object error) {
          Log.warning(
            'Wallet auto-init skipped (${error.runtimeType})',
            name: 'WalletProviders',
            category: LogCategory.system,
          );
          return WalletSnapshot.disabled;
        }),
  );

  ref.onDispose(() {
    final closing = repository.dispose().catchError((Object error) {
      Log.warning(
        'Wallet disposal failed (${error.runtimeType})',
        name: 'WalletProviders',
        category: LogCategory.system,
      );
    });
    closingWallets[pubkey] = closing;
    unawaited(
      closing.whenComplete(() {
        closingWallets.removeWhere(
          (key, value) => key == pubkey && identical(value, closing),
        );
      }),
    );
  });
  return repository;
});

/// Live [WalletSnapshot] stream for UI slots (Settings tile, Wallet hub, Zap
/// sheet). Returns [WalletSnapshot.disabled] when disabled.
final walletSnapshotProvider = StreamProvider<WalletSnapshot>((ref) {
  if (!kZapWalletCompiled) {
    return Stream<WalletSnapshot>.value(WalletSnapshot.disabled);
  }
  final repository = ref.watch(walletRepositoryProvider);
  if (!repository.isEnabled) {
    return Stream<WalletSnapshot>.value(WalletSnapshot.disabled);
  }
  return _emitCurrentThenStream(repository);
});

Stream<WalletSnapshot> _emitCurrentThenStream(
  WalletRepository repository,
) async* {
  yield repository.currentSnapshot;
  yield* repository.snapshotStream;
}
