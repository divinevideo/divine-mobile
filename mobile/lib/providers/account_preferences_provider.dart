// ABOUTME: Binds explicit preference services to the active Nostr account.
// ABOUTME: Keeps auth-dependent lifecycle wiring outside preference construction.

import 'package:account_state_repository/account_state_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/services/account_state_write_barrier.dart';
import 'package:openvine/services/classics_warmup.dart';

/// DeviceScope shares this instance across account-container swaps.
final accountStateWriteBarrierProvider = Provider<AccountStateWriteBarrier>(
  (_) => AccountStateWriteBarrier(),
);

/// Owns one Classics progress writer for an account in the current scope.
final ProviderFamily<ClassicsWarmup, String> classicsWarmupWriterProvider =
    Provider.family<ClassicsWarmup, String>((
      ref,
      viewer,
    ) {
      final writer = ClassicsWarmup(
        ref.watch(sharedPreferencesProvider),
        viewer,
      );
      final close = ref
          .read(accountStateWriteBarrierProvider)
          .register(
            viewer,
            writer.close,
          );
      ref.onDispose(() {
        runProviderDetached(
          close(),
          'close Classics warmup',
          logName: 'ClassicsWarmup',
        );
      });
      return writer;
    });

final accountPreferenceStoreProvider = Provider<AccountPreferenceStore>((ref) {
  final store = AccountPreferenceStore(ref.watch(sharedPreferencesProvider));
  ref.onDispose(store.dispose);
  return store;
});

final accountPreferenceSyncProvider = Provider<AccountStateRepository?>((ref) {
  final identity = ref.watch(
    nostrSessionProvider.select(
      (session) => (
        pubkey: session.pubkey,
        tearingDown: session.phase == NostrSessionPhase.tearingDown,
      ),
    ),
  );
  final store = ref.watch(accountPreferenceStoreProvider);
  final pubkey = identity.pubkey;
  if (pubkey == null || identity.tearingDown) {
    store.detach();
    return null;
  }
  final client = ref.watch(nostrServiceProvider);
  final repository = AccountStateRepository(
    nostrClient: client,
    sharedPreferences: ref.watch(sharedPreferencesProvider),
    pubkey: pubkey,
    signer: () => client.signer,
    namespace: 'divine/preferences/v1',
    primaryRelayUrl: ref.watch(currentEnvironmentProvider).relayUrl,
  );
  // Account erasure closes this repository through the barrier before the
  // identity clears, so this provider and its ready session can outlive it.
  var closed = false;
  final close = ref.read(accountStateWriteBarrierProvider).register(pubkey, () {
    closed = true;
    return Future.wait<void>([
      store.stopProjection(repository),
      repository.close(),
    ]).then((_) {});
  });
  ref.onDispose(() {
    runProviderDetached(
      close(),
      'close account preferences',
      logName: 'AccountPreferences',
    );
  });
  var bound = false;
  void startWhenReady(NostrSessionReadiness session) {
    if (bound &&
        !closed &&
        session.isReadyForActiveClient &&
        session.pubkey == pubkey &&
        identical(session.client, client)) {
      runProviderDetached(
        repository.start(),
        'start account preference sync',
        logName: 'AccountPreferences',
      );
    }
  }

  ref.listen(nostrSessionProvider, (_, next) => startWhenReady(next));
  runProviderDetached(
    () async {
      await store.bind(repository);
      if (ref.mounted) {
        bound = true;
        startWhenReady(ref.read(nostrSessionProvider));
      }
    }(),
    'bind account preferences',
    logName: 'AccountPreferences',
  );
  return repository;
});

/// Conversation dismissals retain their own namespace and boundary semantics.
final accountDmStateProvider = Provider<AccountStateRepository?>((ref) {
  final identity = ref.watch(
    nostrSessionProvider.select(
      (session) => (
        pubkey: session.pubkey,
        tearingDown: session.phase == NostrSessionPhase.tearingDown,
      ),
    ),
  );
  final pubkey = identity.pubkey;
  if (pubkey == null || identity.tearingDown) {
    return null;
  }
  final client = ref.watch(nostrServiceProvider);
  final repository = AccountStateRepository(
    nostrClient: client,
    sharedPreferences: ref.watch(sharedPreferencesProvider),
    pubkey: pubkey,
    signer: () => client.signer,
    namespace: 'divine/dm-dismissals/v1',
    perFieldSnapshots: true,
    storage: DriftAccountStateStorage(
      ref.watch(databaseProvider).accountSyncDao,
      owner: pubkey,
      namespace: 'divine/dm-dismissals/v1',
    ),
  );
  // The barrier can close this repository while the provider stays live.
  var closed = false;
  final close = ref.read(accountStateWriteBarrierProvider).register(pubkey, () {
    closed = true;
    return repository.close();
  });
  ref.onDispose(
    () => runProviderDetached(
      close(),
      'close conversation state',
      logName: 'AccountPreferences',
    ),
  );
  void startWhenReady(NostrSessionReadiness session) {
    if (!closed &&
        session.isReadyForActiveClient &&
        session.pubkey == pubkey &&
        identical(session.client, client)) {
      runProviderDetached(
        repository.start(),
        'start conversation state sync',
        logName: 'AccountPreferences',
      );
    }
  }

  ref.listen(nostrSessionProvider, (_, next) => startWhenReady(next));
  startWhenReady(ref.read(nostrSessionProvider));
  return repository;
});
