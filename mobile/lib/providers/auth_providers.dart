// ABOUTME: Auth & identity Riverpod providers split from app_providers.dart
// ABOUTME: Secure storage, OAuth/Keycast, AuthService keystone, NIP-98/CAWG/NIP-39,
// ABOUTME: account deletion, Zendesk and analytics identity sync (eager)

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:models/models.dart' show UserProfile;
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:openvine/models/auth_rpc_capability.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/models/known_account.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_version_provider.dart';
import 'package:openvine/providers/background_activity_provider.dart';
import 'package:openvine/providers/crash_reporting_provider.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/listenable_provider_bridge.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/pending_verification_storage_queue_provider.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/services/account_deletion_service.dart';
import 'package:openvine/services/auth/account_activation_coordinator.dart';
import 'package:openvine/services/auth/following_prefetch_marker.dart';
import 'package:openvine/services/auth/registered_key_conflict_store.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:openvine/services/c2pa_creator_binding_factory.dart';
import 'package:openvine/services/cawg_verifier_client.dart';
import 'package:openvine/services/nip98_auth_service.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';
import 'package:openvine/services/pending_verification_service.dart';
import 'package:openvine/services/secure_storage_options.dart';
import 'package:openvine/services/video_publish/creator_identity_proof.dart';
import 'package:openvine/services/web_auth_service.dart';
import 'package:openvine/services/zendesk_support_service.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:url_launcher/url_launcher.dart';

part 'auth_providers.g.dart';

/// Secure key storage service (foundational service)
@Riverpod(keepAlive: true)
SecureKeyStorage secureKeyStorage(Ref ref) {
  return SecureKeyStorage();
}

/// OAuth configuration — uses local keycast when running in local environment
const _productionLoginOrigin = 'https://login.divine.video';

@Riverpod(keepAlive: true)
OAuthConfig oauthConfig(Ref ref) {
  final env = ref.watch(currentEnvironmentProvider);
  if (env.environment == AppEnvironment.local) {
    // Not const: localHost resolves per platform at runtime.
    return OAuthConfig(
      serverUrl: 'http://$localHost:$localKeycastPort',
      clientId: 'divine-mobile',
      redirectUri: 'http://$loopbackHost:$localKeycastPort/app/callback',
    );
  }
  return const OAuthConfig(
    serverUrl: _productionLoginOrigin,
    clientId: 'divine-mobile',
    redirectUri: 'https://divine.video/app/callback',
  );
}

@Riverpod(keepAlive: true)
FlutterSecureStorage flutterSecureStorage(Ref ref) => FlutterSecureStorage(
  // Do not enable AndroidOptions.resetOnError here. This storage holds
  // OAuth/Keycast and pending-verification credentials; silently deleting
  // them after a transient Android Keystore read error logs users out.
  aOptions: const AndroidOptions(encryptedSharedPreferences: true),
  // macOS debug builds can't use the data-protection keychain (#5563).
  mOptions: appMacOsSecureStorageOptions(),
);

@Riverpod(keepAlive: true)
SecureKeycastStorage secureKeycastStorage(Ref ref) =>
    SecureKeycastStorage(ref.watch(flutterSecureStorageProvider));

@Riverpod(keepAlive: true)
PendingVerificationService pendingVerificationService(Ref ref) =>
    PendingVerificationService(
      ref.watch(flutterSecureStorageProvider),
      ref.watch(sharedPreferencesProvider),
      storageQueue: ref.watch(pendingVerificationStorageQueueProvider),
    );

@Riverpod(keepAlive: true)
KeycastOAuth oauthClient(Ref ref) {
  final config = ref.watch(oauthConfigProvider);
  final storage = ref.watch(secureKeycastStorageProvider);
  // login.divine.video auth traffic (token, poll, password reset, …).
  // close() owns the injected client.
  final httpClient = ref.watch(instrumentedHttpClientFactoryProvider)();
  final oauth = KeycastOAuth(
    config: config,
    storage: storage,
    httpClient: httpClient,
  );

  ref.onDispose(oauth.close);

  return oauth;
}

/// Web authentication service (for web platform only).
///
/// Kept alive: the service holds the signed-in web session (method, pubkey,
/// signer), and the screen that signs in and the iframe sandbox that later
/// signs with it are different readers. Before #8618 the factory returned a
/// process singleton, which hid that this provider was autoDispose.
@Riverpod(keepAlive: true)
WebAuthService webAuthService(Ref ref) {
  final service = WebAuthService(nip07Service: ref.watch(nip07ServiceProvider));
  ref.onDispose(service.dispose);
  return service;
}

/// Authentication service
@Riverpod(keepAlive: true)
AuthService authService(Ref ref) {
  final keyStorage = ref.watch(secureKeyStorageProvider);
  final userDataCleanupService = ref.watch(userDataCleanupServiceProvider);
  final oauthClient = ref.watch(oauthClientProvider);
  final flutterSecureStorage = ref.watch(flutterSecureStorageProvider);
  final oauthConfig = ref.watch(oauthConfigProvider);
  // currentEnvironmentProvider has no auth or Nostr dependency, so reading it
  // here cannot form a cycle back to this provider.
  final authEnv = ref.read(currentEnvironmentProvider);
  final authService = AuthService(
    backgroundActivityManager: ref.read(backgroundActivityManagerProvider),
    crashReporter: ref.read(crashReportingServiceProvider),
    nip07Service: ref.watch(nip07ServiceProvider),
    userDataCleanupService: userDataCleanupService,
    keyStorage: keyStorage,
    oauthClient: oauthClient,
    flutterSecureStorage: flutterSecureStorage,
    oauthConfig: oauthConfig,
    profileCheckIndexerUrl: authEnv.indexerRelays.first,
    indexerRelays: authEnv.indexerRelays,
    primaryRelayUrl: authEnv.relayUrl,
    launchAuthUrl: (uri) async {
      // Preserves the pre-port behavior exactly: only the canLaunchUrl gate
      // decides launchability; launchUrl's own result stays ignored.
      if (!await canLaunchUrl(uri)) return false;
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return true;
    },
    onExistingProfileDiscovered: existingProfileDiscoveredCallback(ref),
    preFetchFollowing: (pubkeyHex) async {
      // Pre-fetch following from the Funnelcake REST API after authentication
      // is published. This may seed SharedPreferences for a later startup, but
      // must not replace a record another authenticated writer creates while
      // the request is pending.
      final environmentConfig = ref.read(currentEnvironmentProvider);
      // Instrumented and closed here: this one-shot client runs during login,
      // so its latency is worth reporting, and nothing reuses it.
      final httpClient = ref.read(instrumentedHttpClientFactoryProvider)();
      final client = FunnelcakeApiClient(
        baseUrl: environmentConfig.apiBaseUrl,
        httpClient: httpClient,
        appVersion: ref.watch(appVersionProvider),
      );
      final prefs = ref.read(sharedPreferencesProvider);
      try {
        final result = await client.getFollowing(
          pubkey: pubkeyHex,
          limit: 5000,
        );
        await persistFollowingPrefetchForAuthRedirect(
          prefs: prefs,
          pubkeyHex: pubkeyHex,
          pubkeys: result.pubkeys,
          reportedTotal: result.total,
        );
        Log.info(
          'Pre-fetched ${result.pubkeys.length} following for '
          'router redirect cache',
          name: 'AuthService',
          category: LogCategory.auth,
        );
      } finally {
        httpClient.close();
      }
    },
  );
  ref.onDispose(() => unawaited(authService.dispose()));
  return authService;
}

/// Builds the callback that caches a verified kind-0 found by the post-sign-in
/// profile check.
///
/// It writes through `UserProfilesDao.upsertProfile`, which keeps the newer
/// kind-0 and honours vanish tombstones. It must not read
/// `profileRepositoryProvider`: that provider depends on [authServiceProvider]
/// through `nostrSessionProvider`, so reading it from this [ref] is a circular
/// dependency that Riverpod rejects in debug builds.
ExistingProfileDiscoveredCallback existingProfileDiscoveredCallback(Ref ref) {
  return (event) async {
    if (!ref.mounted) return;
    await ref
        .read(databaseProvider)
        .userProfilesDao
        .upsertProfile(UserProfile.fromNostrEvent(event));
  };
}

/// Persists a successful following response for synchronous route decisions.
///
/// An empty list is meaningful: it distinguishes "fetched and follows nobody"
/// from "not fetched yet", preventing every later login from repeating the
/// same blocking request.
///
/// [reportedTotal] is the count the index says the account has. An empty page
/// beside a non-zero count is the index contradicting itself — it has not
/// caught up with the account's published follows — so nothing is recorded and
/// the next login asks again rather than treating the gap as an answer.
///
/// A non-empty response only seeds an absent cache. Authentication is already
/// published while this request runs, so any record now present was written by
/// a newer authenticated operation and must remain unchanged.
Future<void> persistFollowingPrefetchForAuthRedirect({
  required SharedPreferences prefs,
  required String pubkeyHex,
  required List<String> pubkeys,
  int reportedTotal = 0,
}) async {
  if (pubkeys.isEmpty && reportedTotal > 0) {
    Log.warning(
      'Following index returned no pubkeys but reports $reportedTotal — '
      'not recording the prefetch as complete',
      name: 'AuthService',
      category: LogCategory.auth,
    );
    return;
  }
  if (pubkeys.isNotEmpty) {
    final seeded = await seedFollowingCacheIfAbsent(
      prefs: prefs,
      pubkeyHex: pubkeyHex,
      pubkeys: pubkeys,
    );
    if (!seeded) {
      Log.debug(
        'Keeping following cache written while auth prefetch was pending',
        name: 'AuthService',
        category: LogCategory.auth,
      );
    }
  }
  await markFollowingPrefetchComplete(prefs, pubkeyHex);
}

/// Current auth state, kept in sync with [AuthService.authStateStream].
///
/// Widgets should watch this instead of `authService.authState` directly
/// so they rebuild when authentication state changes. Each streamed value
/// becomes the notifier's state; the provider itself is not rebuilt, so its
/// stream subscription survives every auth transition.
@Riverpod(keepAlive: true)
class CurrentAuthState extends _$CurrentAuthState {
  @override
  AuthState build() {
    final authService = ref.watch(authServiceProvider);
    final subscription = authService.authStateStream.listen((authState) {
      state = authState;
    });
    ref.onDispose(subscription.cancel);
    return authService.authState;
  }
}

/// Terminal account proof, assigned only after native storage and the host
/// frame have committed. A repeated auth enum cannot represent that boundary.
@Riverpod(keepAlive: true)
class CurrentAccountActivationReceipt
    extends _$CurrentAccountActivationReceipt {
  @override
  AccountActivationReceipt? build() {
    final authService = ref.watch(authServiceProvider);
    final subscription = authService.accountActivationChanges.listen((_) {
      // A stream notification cannot supply authority by itself. Read the
      // service's verified current receipt after its terminal assignment.
      state = authService.committedAccountActivationReceipt;
    });
    ref.onDispose(subscription.cancel);
    return authService.committedAccountActivationReceipt;
  }
}

/// Current active-key conflict and its sign-in recovery context.
final registeredKeyConflictStoreProvider = Provider<RegisteredKeyConflictStore>(
  (ref) {
    final store = RegisteredKeyConflictStore(ref.watch(authServiceProvider));
    ref.onDispose(store.dispose);
    return store;
  },
);

final _registeredKeyConflictStateProvider =
    NotifierProvider<RegisteredKeyConflictNotifier, RegisteredKeyConflict?>(
      RegisteredKeyConflictNotifier.new,
    );

class RegisteredKeyConflictNotifier extends Notifier<RegisteredKeyConflict?> {
  @override
  RegisteredKeyConflict? build() {
    ref.watch(currentAccountActivationReceiptProvider);
    final authState = ref.watch(currentAuthStateProvider);
    final authService = ref.watch(authServiceProvider);
    final store = ref.watch(registeredKeyConflictStoreProvider);
    store.syncAuthState(authState);
    final storeSubscription = store.stream.listen((_) {
      state = store.current;
    });
    final authSubscription = authService.authStateStream.listen(
      store.syncAuthState,
    );
    ref.onDispose(storeSubscription.cancel);
    ref.onDispose(authSubscription.cancel);
    return store.current;
  }
}

/// Read-only recovery context; callers can override this boundary in UI tests.
final registeredKeyConflictProvider = Provider<RegisteredKeyConflict?>(
  (ref) => ref.watch(_registeredKeyConflictStateProvider),
);

/// Boundary-safe auth helper for recorder exits.
///
/// UI callers need to know whether auth restore has reached an authenticated
/// state, but they should not import service-layer auth types directly.
final recorderExitAuthGateProvider = Provider<RecorderExitAuthGate>((ref) {
  return RecorderExitAuthGate(ref.watch(authServiceProvider));
});

class RecorderExitAuthGate {
  RecorderExitAuthGate(this._authService);

  final AuthService _authService;

  Duration get restoreTimeout => AuthService.startupAuthRestoreTimeout;

  bool get isRestoring => _isStartupAuthRestoreState(_authService.authState);

  Future<bool> waitForAuthenticatedOrTerminal() async {
    var authState = _authService.authState;
    if (_isStartupAuthRestoreState(authState)) {
      try {
        authState = await _authService.authStateStream
            .firstWhere((state) => !_isStartupAuthRestoreState(state))
            .timeout(restoreTimeout);
      } on TimeoutException {
        authState = _authService.authState;
      }
    }

    return authState == AuthState.authenticated;
  }

  bool _isStartupAuthRestoreState(AuthState state) {
    return state == AuthState.checking || state == AuthState.authenticating;
  }
}

/// Current RPC capability, kept in sync with
/// [AuthService.authRpcCapabilityStream].
///
/// Widgets and repositories should watch this instead of polling
/// [AuthService.authRpcCapability] directly. Each streamed value becomes the
/// notifier's state; the provider itself is not rebuilt on a change.
@Riverpod(keepAlive: true)
class CurrentAuthRpcCapability extends _$CurrentAuthRpcCapability {
  @override
  AuthRpcCapability build() {
    final authService = ref.watch(authServiceProvider);
    final subscription = authService.authRpcCapabilityStream.listen((
      capability,
    ) {
      state = capability;
    });
    ref.onDispose(subscription.cancel);
    return authService.authRpcCapability;
  }
}

/// Whether the Divine OAuth session expired and needs a fresh sign-in, kept in
/// sync with [AuthService.expiredOAuthSessionListenable].
///
/// Watch this instead of reading [AuthService.hasExpiredOAuthSession] beside
/// [currentAuthStateProvider]. A refused mid-session refresh flips the flag
/// while auth state stays `authenticated`, and re-emitting an equal auth state
/// notifies no watcher (#9943).
@Riverpod(keepAlive: true)
class HasExpiredOAuthSession extends _$HasExpiredOAuthSession {
  @override
  bool build() {
    final expired = ref
        .watch(authServiceProvider)
        .expiredOAuthSessionListenable;
    listenForProviderLifetime(ref, expired, () => state = expired.value);
    return expired.value;
  }
}

/// Provider that fetches the list of known accounts from the auth service.
///
/// Invalidate this provider after sign-in or sign-out to refresh the list.
@riverpod
Future<List<KnownAccount>> knownAccounts(Ref ref) {
  final authService = ref.watch(authServiceProvider);
  // Rebuild when auth state changes so the list stays current.
  ref.watch(currentAuthStateProvider);
  return authService.getKnownAccounts();
}

/// Provider for user-signed creator-binding assertions.
final nostrCreatorBindingServiceProvider = Provider<NostrCreatorBindingService>(
  (ref) {
    ref.watch(currentAuthStateProvider);
    final authService = ref.watch(authServiceProvider);
    return NostrCreatorBindingService(identity: authService.currentIdentity);
  },
);

/// Builds the creator binding embedded in every C2PA manifest this app signs.
///
/// The account is read when a file is signed rather than when this provider
/// is built, so it is not watched here.
final c2paCreatorBindingFactoryProvider = Provider<C2paCreatorBindingFactory>(
  (ref) => C2paCreatorBindingFactory(
    bindingService: () => ref.read(nostrCreatorBindingServiceProvider),
    nip05: () => ref.read(authServiceProvider).currentProfile?.nip05,
  ),
);

/// Provider for the CAWG verifier base URI.
final cawgVerifierBaseUriProvider = Provider<Uri>((ref) {
  return Uri.parse(
    const String.fromEnvironment(
      'CAWG_VERIFIER_BASE_URL',
      defaultValue: 'https://verifyer.divine.video',
    ),
  );
});

/// Provider for the optional CAWG identity verifier client.
final cawgVerifierClientProvider = Provider<CawgVerifierClient>((ref) {
  final baseUri = ref.watch(cawgVerifierBaseUriProvider);
  // The client's own dispose() only closes a client it created, so the
  // injected one is closed here.
  final httpClient = ref.watch(instrumentedHttpClientFactoryProvider)();
  final client = CawgVerifierClient(baseUri: baseUri, httpClient: httpClient);
  ref.onDispose(client.dispose);
  ref.onDispose(httpClient.close);
  return client;
});

/// Adds the identity of the account posting a video to the video's proof.
///
/// The binding, the NIP-05 and the verifier are read for each video rather
/// than when this provider is built, so none of them is watched here.
final creatorIdentityProofProvider = Provider<CreatorIdentityProof>(
  (ref) => CreatorIdentityProof(
    createBinding: (filePath) async {
      final owner = ref.read(authServiceProvider).currentPublicKeyHex;
      if (owner == null) return null;
      bool current() =>
          ref.mounted &&
          ref.read(authServiceProvider).currentPublicKeyHex == owner;

      // The sign-in profile is minimal. Only use the local public profile
      // belonging to this signer. A cache miss still permits a file binding.
      String? nip05;
      try {
        final profile = await ref
            .read(profileRepositoryProvider)
            ?.getCachedProfile(pubkey: owner);
        if (profile != null && profile.pubkey == owner) {
          final claim = profile.nip05?.trim();
          if (claim != null && claim.isNotEmpty) nip05 = claim;
        }
      } on Exception {
        Log.warning(
          'Creator profile cache unavailable',
          name: 'CreatorIdentityProof',
          category: LogCategory.video,
        );
      }
      if (!current()) return null;
      final binding = await ref
          .read(c2paCreatorBindingFactoryProvider)
          .create(
            filePath,
            claims: CreatorBindingClaims(nip05: nip05),
          );
      if (!current() || binding == null || binding.pubkey != owner) return null;
      return (binding: binding, nip05: nip05);
    },
    verifyClaims: (request) async {
      if (!ref.mounted ||
          ref.read(authServiceProvider).currentPublicKeyHex != request.pubkey) {
        return null;
      }
      return ref.read(cawgVerifierClientProvider).verifyClaims(request);
    },
  ),
);

/// Provider that sets Zendesk user identity when auth state changes.
///
/// Activated by `AppRootSideEffects`, above `MaterialApp.router`, so the
/// identity is mirrored for the whole process rather than from the moment the
/// bottom-nav shell mounts.
@Riverpod(keepAlive: true)
void zendeskIdentitySync(Ref ref) {
  final authService = ref.watch(authServiceProvider);
  final profileRepository = ref.watch(profileRepositoryProvider);

  // Set initial identity if already authenticated
  if (authService.isAuthenticated && authService.currentPublicKeyHex != null) {
    runProviderDetached(
      _setZendeskIdentity(
        authService.currentPublicKeyHex!,
        profileRepository,
        ref,
      ),
      'set the initial Zendesk identity',
      logName: 'ZendeskIdentitySync',
    );
  }

  // Listen to auth state changes
  final subscription = authService.authStateStream.listen((authState) async {
    if (authState == AuthState.authenticated) {
      final pubkeyHex = authService.currentPublicKeyHex;
      if (pubkeyHex != null) {
        await _setZendeskIdentity(pubkeyHex, profileRepository, ref);
      }
    } else if (authState == AuthState.unauthenticated) {
      await ZendeskSupportService.clearUserIdentity();
      Log.info(
        'Zendesk identity cleared on logout',
        name: 'ZendeskIdentitySync',
        category: LogCategory.system,
      );
    }
  });

  ref.onDispose(subscription.cancel);
}

/// Provider that mirrors the authenticated identity into Firebase Analytics
/// and Crashlytics.
///
/// Deliberately independent of [zendeskIdentitySync]: campaign attribution
/// joins BigQuery `user_id` against the ClickHouse pubkey, so it must not be
/// coupled to the lifetime of the support-desk integration.
///
/// Activated by `AppRootSideEffects`. It used to be activated from
/// `AppShell.build()`, which left every crash report and analytics event
/// before the first bottom-nav tab — splash, auth restore, sign-up, e-mail
/// verification, onboarding — without a `user_id`.
@Riverpod(keepAlive: true)
void analyticsIdentitySync(Ref ref) {
  final authService = ref.watch(authServiceProvider);
  final coordinator = ref.read(analyticsIdentityCoordinatorProvider);

  final restoredPubkeyHex = authService.currentPublicKeyHex;
  if (authService.isAuthenticated && restoredPubkeyHex != null) {
    unawaited(coordinator.setUserId(restoredPubkeyHex));
  }

  final subscription = authService.authStateStream.listen((authState) async {
    if (authState == AuthState.authenticated) {
      await coordinator.setUserId(authService.currentPublicKeyHex);
    } else if (authState == AuthState.unauthenticated) {
      await coordinator.setUserId(null);
    }
  });

  ref.onDispose(subscription.cancel);
}

/// Helper to set Zendesk identity from pubkey
Future<void> _setZendeskIdentity(
  String pubkeyHex,
  ProfileRepository? profileRepository,
  Ref ref,
) async {
  try {
    final npub = NostrKeyUtils.encodePubKey(pubkeyHex);

    // 1. Store the account before anything is awaited, so a form the previous
    // account is still sending sees the change. Its name follows below.
    if (ZendeskSupportService.userNpub != npub) {
      ZendeskSupportService.setUserIdentity(npub: npub);
    }

    // 2. Store auth context so the first real support/reporting action lazily
    // initializes the native SDK and fetches a fresh pre-auth JWT (5-minute
    // TTL) without blocking startup on native SDK init or a network call.
    try {
      final nip98Service = ref.read(nip98AuthServiceProvider);
      final relayManagerUrl = ref
          .read(currentEnvironmentProvider)
          .relayManagerApiUrl;

      ZendeskSupportService.storeAuthContext(
        nip98Service: nip98Service,
        relayManagerUrl: relayManagerUrl,
      );
    } catch (e) {
      Log.warning(
        'Failed to store Zendesk auth context: $e',
        name: 'ZendeskIdentitySync',
        category: LogCategory.system,
      );
    }

    // 3. Add the cached name, unless the account changed during the read.
    final profile = await profileRepository?.getCachedProfile(
      pubkey: pubkeyHex,
    );
    if (ZendeskSupportService.userNpub != npub) return;
    ZendeskSupportService.setUserIdentity(
      displayName: profile?.bestDisplayName,
      nip05: profile?.nip05,
      npub: npub,
    );

    Log.info(
      'Zendesk identity staged for authenticated user',
      name: 'ZendeskIdentitySync',
      category: LogCategory.system,
    );
  } catch (e) {
    Log.warning(
      'Failed to set Zendesk identity: $e',
      name: 'ZendeskIdentitySync',
      category: LogCategory.system,
    );
  }
}

/// Provider for [VerifierClient] pointed at the current environment's
/// verifier base URL. Stateless — every call hits the network.
@Riverpod(keepAlive: true)
VerifierClient verifierClient(Ref ref) {
  final env = ref.watch(currentEnvironmentProvider);
  final httpClient = ref.watch(instrumentedHttpClientFactoryProvider)();
  ref.onDispose(httpClient.close);
  return VerifierClient(baseUrl: env.verifierBaseUrl, httpClient: httpClient);
}

/// Provider for [IdentityClaimsRepository] composing the verifier client
/// with NIP-39 i tag parsing, the persistent verdict cache (#3936) and the
/// kind-10011 write path behind the in-app verify flow.
///
/// The write dependencies are wired unconditionally even though most
/// consumers only render someone else's chips: the signer scopes every write
/// to the current user, so a read-only consumer holding this instance cannot
/// write with it. Consumers already re-key their blocs on this repository's
/// identity, which is what keeps a post-auth-flip client from being captured.
@Riverpod(keepAlive: true)
IdentityClaimsRepository identityClaimsRepository(Ref ref) {
  final authService = ref.watch(authServiceProvider);
  final database = ref.watch(databaseProvider);
  return IdentityClaimsRepository(
    verifierClient: ref.watch(verifierClientProvider),
    identityVerificationsDao: database.identityVerificationsDao,
    nostrClient: ref.watch(nostrServiceProvider),
    signEvent: authService.createAndSignEvent,
    // Checks that run on screen open must not launch an external signer
    // (NIP-55) or a bunker prompt over the app.
    signPassively: ({required content, required tags}) =>
        authService.createAndSignEvent(
          kind: EventKind.httpAuth,
          content: content,
          tags: tags,
          allowUserInteraction: false,
        ),
    identityEventsDao: database.identityEventsDao,
  );
}

/// NIP-98 authentication service
@riverpod
Nip98AuthService nip98AuthService(Ref ref) {
  final authService = ref.watch(authServiceProvider);
  final service = Nip98AuthService(authService: authService);
  ref.onDispose(service.dispose);
  return service;
}

/// Account Deletion Service for NIP-62 Request to Vanish
@riverpod
AccountDeletionService accountDeletionService(Ref ref) {
  final nostrService = ref.watch(nostrServiceProvider);
  final authService = ref.watch(authServiceProvider);
  return AccountDeletionService(
    nostrService: nostrService,
    authService: authService,
  );
}
