// ABOUTME: Unit tests for wallet access-mode resolution, deletion guards, and cleanup.
// ABOUTME: Runs in default CI (ENABLE_ZAP_WALLET=false) by exercising pure helpers directly.

import 'dart:async';
import 'dart:io';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/config/wallet_build_config.dart';
import 'package:openvine/features/wallet/screens/wallet_screen.dart';
import 'package:openvine/features/wallet/storage/secure_wallet_local_store.dart';
import 'package:openvine/features/wallet/wallet_payment_failure_message.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/account_enforcement_status.dart';
import 'package:openvine/models/protected_minor_status.dart';
import 'package:openvine/providers/account_enforcement_providers.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/wallet_providers.dart';
import 'package:openvine/repositories/protected_minor_repository.dart';
import 'package:openvine/screens/settings/account_status_screen.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet_repository/wallet_repository.dart';

import '../../helpers/test_provider_overrides.dart';

class _MinorRepository extends Mock implements ProtectedMinorRepository {}

class _MockAndroidSigner extends Mock implements AndroidNostrSigner {}

class _MockBunkerSigner extends Mock implements NostrSigner {}

class _MockWalletStore extends Mock implements SecureWalletLocalStore {}

class _MockWalletAuthService extends Mock implements AuthService {}

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

class _ThrowingLocalStore implements WalletLocalStore {
  @override
  Future<WalletLocalState?> read(String accountPubkey) async {
    throw StateError('keystore unavailable');
  }

  @override
  Future<void> write(WalletLocalState state) async {}

  @override
  Future<void> delete(String accountPubkey) async {}
}

class _FakeDeletionWalletRepository implements WalletRepository {
  _FakeDeletionWalletRepository({
    required WalletSnapshot initialSnapshot,
    this.refreshedSnapshot,
    this.refreshError,
  }) : _snapshot = initialSnapshot;

  WalletSnapshot _snapshot;
  final WalletSnapshot? refreshedSnapshot;
  final Object? refreshError;
  int refreshCalls = 0;
  int clearCalls = 0;
  int disposeCalls = 0;

  @override
  bool get isEnabled => _snapshot.isEnabled;

  @override
  WalletSnapshot get currentSnapshot => _snapshot;

  @override
  String? get pendingExportedToken => null;

  @override
  Stream<WalletSnapshot> get snapshotStream => const Stream.empty();

  @override
  Future<WalletSnapshot> refresh() async {
    refreshCalls++;
    if (refreshError case final error?) throw error;
    if (refreshedSnapshot case final next?) {
      _snapshot = next;
    }
    return _snapshot;
  }

  @override
  Future<void> clearLocalState() async {
    clearCalls++;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }

  @override
  Future<WalletInitResult> ensureInitialized({bool userInitiated = false}) =>
      throw UnimplementedError();

  @override
  Future<WalletSnapshot> addMint(String mintUrl) => throw UnimplementedError();

  @override
  Future<DepositQuote> createDepositQuote({
    required int amountSats,
    String? mintUrl,
  }) => throw UnimplementedError();

  @override
  Future<int> claimDeposit({
    required String mintUrl,
    required String quoteId,
  }) => throw UnimplementedError();

  @override
  TokenRedeemPreview inspectTokenForRedeem(String encodedToken) =>
      throw UnimplementedError();

  @override
  Future<int> redeemCashuToken(String encodedToken) =>
      throw UnimplementedError();

  @override
  Future<String> exportCashuToken({
    required int amountSats,
    String? mintUrl,
    String? memo,
  }) => throw UnimplementedError();

  @override
  Future<bool> checkExportedToken() => throw UnimplementedError();

  @override
  Future<MeltQuotePreview> previewWithdrawInvoice({
    required String bolt11,
    String? mintUrl,
  }) => throw UnimplementedError();

  @override
  Future<ZapPaymentResult> meltToInvoice({
    required String bolt11,
    String? mintUrl,
  }) => throw UnimplementedError();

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
  }) => throw UnimplementedError();

  @override
  Future<List<WalletHistoryEntry>> fetchHistory({int limit = 50}) async =>
      const [];
}

void main() {
  const pubkey =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const otherPubkey =
      'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

  group('wallet session lifecycle', () {
    if (!kZapWalletCompiled) return;

    test(
      'checks the newly created wallet when an account becomes protected',
      () async {
        final client = MockNostrClient();
        final walletStore = _MockWalletStore();
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(pubkey);
        var hasWallet = false;
        var isProtected = false;
        when(() => walletStore.hasLocalWallet(pubkey))
            .thenAnswer((_) async => hasWallet);
        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            activeEnforcementPubkeyProvider.overrideWithValue(pubkey),
            isProtectedMinorProvider.overrideWith((_) => isProtected),
            protectedMinorClearanceProvider.overrideWithValue(true),
            isAccountEnforcedProvider.overrideWithValue(false),
            isAccountEnforcementClearedProvider.overrideWithValue(true),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: pubkey,
                  client: client,
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);
        final mode = container.listen(walletAccessModeProvider, (_, _) {});
        expect(mode.read(), WalletAccessMode.full);
        verifyNever(() => walletStore.hasLocalWallet(pubkey));

        hasWallet = true;
        isProtected = true;
        container.invalidate(isProtectedMinorProvider);
        expect(mode.read(), WalletAccessMode.disabled);
        await container.read(walletHasLocalStateProvider(pubkey).future);
        expect(mode.read(), WalletAccessMode.withdrawOnly);
      },
    );

    for (final simulateMinor in [true, false]) {
      testWidgets(
        'a simulated ${simulateMinor ? "minor" : "closure"} cannot start '
        'endpoint retraction or an interactive retry',
        (tester) async {
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();
          final client = MockNostrClient();
          final auth = _MockWalletAuthService();
          when(() => auth.currentPublicKeyHex).thenReturn(pubkey);
          when(() => client.hasKeys).thenReturn(true);
          when(() => client.publicKey).thenReturn(pubkey);
          when(() => auth.authenticationSource)
              .thenReturn(AuthenticationSource.divineOAuth);
          var starts = 0;
          when(() => client.signer).thenAnswer((_) {
            starts++;
            throw StateError('stop before signing');
          });
          final repository = _MinorRepository();
          final realStatus = Completer<ProtectedMinorStatus>();
          when(repository.fetchCurrentStatus)
              .thenAnswer((_) => realStatus.future);
          final container = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              keycastSignalApplicableProvider.overrideWithValue(true),
              if (simulateMinor)
                accountEnforcementStatusProvider.overrideWith(
                  (_) => const AccountEnforcementStatus(
                    kind: AccountEnforcementKind.noRestrictionReported,
                  ),
                ),
              protectedMinorRepositoryProvider.overrideWithValue(repository),
              currentAuthStateProvider.overrideWithValue(
                AuthState.authenticated,
              ),
              authServiceProvider.overrideWithValue(auth),
              activeEnforcementPubkeyProvider.overrideWithValue(pubkey),
              isAppInForegroundProvider.overrideWithValue(true),
              if (simulateMinor)
                isAccountEnforcedProvider.overrideWithValue(false),
              if (!simulateMinor)
                isProtectedMinorProvider.overrideWithValue(false),
              nostrSessionProvider.overrideWith(
                () => FixedNostrSession(
                  NostrSessionReadiness.nostrReady(
                    pubkey: pubkey,
                    client: client,
                  ),
                ),
              ),
            ],
          );
          try {
            if (simulateMinor) {
              await container
                  .read(protectedMinorOverrideServiceProvider)
                  .setOverride(true);
            } else {
              container
                  .read(accountEnforcementDevOverrideProvider.notifier)
                  .simulate(
                    const AccountEnforcementStatus(
                      kind: AccountEnforcementKind.banned,
                    ),
                  );
            }
            container.listen(
              walletReceiveEndpointRetractionProvider,
              (_, _) {},
            );
            await tester.pump();
            if (simulateMinor) {
              await container.read(protectedMinorStatusProvider.future);
            } else {
              await container.read(accountEnforcementStatusProvider.future);
            }
            await tester.pump();
            expect(
              container.read(
                simulateMinor
                    ? isProtectedMinorProvider
                    : isAccountEnforcedProvider,
              ),
              isTrue,
            );
            container.read(walletReceiveEndpointRetractionProvider);
            await tester.pump();
            expect(starts, 0);
            if (simulateMinor) {
              expect(container.read(protectedMinorClearanceProvider), isFalse);
            }
            retryWalletReceiveEndpointRetractionInteractively(container);
            container.read(walletReceiveEndpointRetractionProvider);
            await tester.pump();
            expect(starts, 0);
            if (simulateMinor) {
              await container
                  .read(protectedMinorOverrideServiceProvider)
                  .clearOverride();
              container
                  .read(protectedMinorRecheckProvider.notifier)
                  .requireFreshAnswer();
              await tester.pump();
              expect(
                container
                    .read(protectedMinorStickyStoreProvider)
                    .lastKnownFor(pubkey),
                isNull,
              );
              expect(starts, 0);
              expect(
                container.read(protectedMinorStatusProvider).isLoading,
                isTrue,
              );
              realStatus.complete(ProtectedMinorStatus.protected());
              await container.read(protectedMinorStatusProvider.future);
              await tester.pump();
              expect(container.read(protectedMinorRetractionProvider), isTrue);
              container.read(walletReceiveEndpointRetractionProvider);
              await tester.pump();
              expect(starts, 1);
            }
          } finally {
            container.dispose();
          }
        },
      );
    }

    // Enforced accounts and marked minors both stop receiving, whether or not
    // a wallet screen is open.
    for (final (label, isMinor, isEnforced) in [
      ('a protected minor', true, false),
      ('an enforced account', false, true),
    ]) {
      testWidgets('retries retraction for $label without a wallet consumer', (
        tester,
      ) async {
        final signer = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final account = (await signer.getPublicKey())!;
        final client = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        final amber = _MockAndroidSigner();
        registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
        when(() => auth.currentPublicKeyHex).thenReturn(account);
        when(
          () => auth.currentIdentity,
        ).thenReturn(AmberNostrIdentity(pubkey: account, amberSigner: amber));
        when(() => amber.signEventWithoutUserInteraction(any())).thenAnswer(
          (call) => signer.signEvent(call.positionalArguments.single as Event),
        );
        when(() => walletStore.read(account)).thenAnswer((_) async => null);
        when(() => client.signer).thenReturn(signer);
        when(() => client.writableRelays)
            .thenReturn(const ['wss://relay.example.com']);
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(account);
        when(
          () => client.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: account,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
        var attempts = 0;
        when(
          () => client.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((invocation) async {
          attempts++;
          final event = invocation.positionalArguments.first as Event;
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: attempts > 1 ? const ['wss://relay.example.com'] : [],
            rejectedBy: const {},
            noResponseFrom: attempts == 1
                ? const ['wss://relay.example.com']
                : [],
          );
        });
        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(auth),
            activeEnforcementPubkeyProvider.overrideWithValue(account),
            isProtectedMinorProvider.overrideWithValue(isMinor),
            protectedMinorStatusProvider.overrideWith(
              (_) => ProtectedMinorStatus.protected(),
            ),
            isAccountEnforcedProvider.overrideWithValue(isEnforced),
            isAppInForegroundProvider.overrideWithValue(true),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: account,
                  client: client,
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);
        container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});
        await tester.pump();
        expect(attempts, 1);

        await tester.pump(const Duration(minutes: 2));
        expect(attempts, 2);

        await tester.pump(const Duration(minutes: 2));
        expect(attempts, 2);
        verifyNever(() => amber.signEvent(any()));
      });
    }

    testWidgets(
      'keeps NIP-46 retraction silent in the background and completes after '
      'explicit Account Status retry',
      (tester) async {
        final localSigner = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final account = (await localSigner.getPublicKey())!;
        final bunkerSigner = _MockBunkerSigner();
        final bunkerIdentity = BunkerNostrIdentity(
          pubkey: account,
          remoteSigner: bunkerSigner,
        );
        final client = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
        when(() => auth.currentPublicKeyHex).thenReturn(account);
        when(() => auth.currentIdentity).thenReturn(bunkerIdentity);
        when(bunkerSigner.getPublicKey).thenAnswer((_) async => account);
        when(() => bunkerSigner.signEvent(any())).thenAnswer(
          (call) =>
              localSigner.signEvent(call.positionalArguments.single as Event),
        );
        when(() => walletStore.read(account)).thenAnswer((_) async => null);
        when(() => client.signer).thenReturn(bunkerIdentity);
        when(() => client.writableRelays)
            .thenReturn(const ['wss://relay.example.com']);
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(account);
        when(
          () => client.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: account,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
        final published = <Event>[];
        when(
          () => client.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((invocation) async {
          final event = invocation.positionalArguments.first as Event;
          published.add(event);
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.example.com'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });
        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(auth),
            activeEnforcementPubkeyProvider.overrideWithValue(account),
            isProtectedMinorProvider.overrideWithValue(false),
            isAccountEnforcedProvider.overrideWithValue(true),
            isAppInForegroundProvider.overrideWithValue(true),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: account,
                  client: client,
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);
        container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});

        // Automatic background startup + 2-minute retry stay silent.
        await tester.pump();
        expect(published, isEmpty);
        verifyNever(() => bunkerSigner.signEvent(any()));

        await tester.pump(const Duration(minutes: 2));
        expect(published, isEmpty);
        verifyNever(() => bunkerSigner.signEvent(any()));

        // Explicit user-approved retry in Account Status completes retraction.
        retryAccountEnforcementStatus(container);
        await tester.pump(Duration.zero);
        expect(published, hasLength(1));
        expect(published.single.kind, WalletKind.deletion);
        verify(() => bunkerSigner.signEvent(any())).called(1);

        // Once completed, neither timer ticks nor another retry re-prompts.
        await tester.pump(const Duration(minutes: 2));
        retryAccountEnforcementStatus(container);
        await tester.pump(Duration.zero);
        expect(published, hasLength(1));
        verifyNoMoreInteractions(bunkerSigner);
      },
    );

    testWidgets(
      'allows explicit interactive retraction retry for a NIP-46 protected '
      'minor without background prompting',
      (tester) async {
        final localSigner = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final account = (await localSigner.getPublicKey())!;
        final bunkerSigner = _MockBunkerSigner();
        final bunkerIdentity = BunkerNostrIdentity(
          pubkey: account,
          remoteSigner: bunkerSigner,
        );
        final client = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
        when(() => auth.currentPublicKeyHex).thenReturn(account);
        when(() => auth.currentIdentity).thenReturn(bunkerIdentity);
        when(bunkerSigner.getPublicKey).thenAnswer((_) async => account);
        when(() => bunkerSigner.signEvent(any())).thenAnswer(
          (call) =>
              localSigner.signEvent(call.positionalArguments.single as Event),
        );
        when(() => walletStore.read(account)).thenAnswer((_) async => null);
        when(() => client.signer).thenReturn(bunkerIdentity);
        when(() => client.writableRelays)
            .thenReturn(const ['wss://relay.example.com']);
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(account);
        when(
          () => client.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: account,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
        final published = <Event>[];
        when(
          () => client.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((invocation) async {
          final event = invocation.positionalArguments.first as Event;
          published.add(event);
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.example.com'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });
        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(auth),
            activeEnforcementPubkeyProvider.overrideWithValue(account),
            isProtectedMinorProvider.overrideWithValue(true),
            protectedMinorStatusProvider.overrideWith(
              (_) => ProtectedMinorStatus.protected(),
            ),
            isAccountEnforcedProvider.overrideWithValue(false),
            isAppInForegroundProvider.overrideWithValue(true),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: account,
                  client: client,
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);
        container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});

        await tester.pump();
        expect(published, isEmpty);
        verifyNever(() => bunkerSigner.signEvent(any()));

        retryWalletReceiveEndpointRetractionInteractively(container);
        await tester.pump(Duration.zero);
        expect(published, hasLength(1));
        expect(published.single.kind, WalletKind.deletion);
        verify(() => bunkerSigner.signEvent(any())).called(1);
      },
    );

    testWidgets(
      'does not arm a stale interactive grant when Wallet Refresh runs '
      'before retraction is required',
      (tester) async {
        final localSigner = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final account = (await localSigner.getPublicKey())!;
        final bunkerSigner = _MockBunkerSigner();
        final bunkerIdentity = BunkerNostrIdentity(
          pubkey: account,
          remoteSigner: bunkerSigner,
        );
        final client = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        var isEnforced = false;
        registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
        when(() => auth.currentPublicKeyHex).thenReturn(account);
        when(() => auth.currentIdentity).thenReturn(bunkerIdentity);
        when(bunkerSigner.getPublicKey).thenAnswer((_) async => account);
        when(() => bunkerSigner.signEvent(any())).thenAnswer(
          (call) =>
              localSigner.signEvent(call.positionalArguments.single as Event),
        );
        when(() => walletStore.read(account)).thenAnswer((_) async => null);
        when(() => client.signer).thenReturn(bunkerIdentity);
        when(() => client.writableRelays)
            .thenReturn(const ['wss://relay.example.com']);
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(account);
        when(
          () => client.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: account,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));

        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(auth),
            activeEnforcementPubkeyProvider.overrideWithValue(account),
            isProtectedMinorProvider.overrideWithValue(false),
            isAccountEnforcedProvider.overrideWith((_) => isEnforced),
            accountEnforcementStatusProvider.overrideWith(
              (_) =>
                  Future<AccountEnforcementStatus>.error(Exception('offline')),
            ),
            isAppInForegroundProvider.overrideWithValue(true),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: account,
                  client: client,
                ),
              ),
            ),
          ],
        );
        try {
          container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});
          await tester.pump(Duration.zero);

          // Refresh while enforcement status is indeterminate (!shouldRetract).
          retryWalletReceiveEndpointRetractionInteractively(container);
          await tester.pump(Duration.zero);

          // Later background transition to enforced must remain silent.
          isEnforced = true;
          container.invalidate(isAccountEnforcedProvider);
          await tester.pump(Duration.zero);
          verifyNever(() => bunkerSigner.signEvent(any()));
        } finally {
          container.dispose();
        }
      },
    );

    testWidgets(
      'clears Account Status retry grant when the status fetch settles in '
      'error so a later background flip stays silent',
      (tester) async {
        final localSigner = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final account = (await localSigner.getPublicKey())!;
        final bunkerSigner = _MockBunkerSigner();
        final bunkerIdentity = BunkerNostrIdentity(
          pubkey: account,
          remoteSigner: bunkerSigner,
        );
        final client = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        var isEnforced = false;
        registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
        when(() => auth.currentPublicKeyHex).thenReturn(account);
        when(() => auth.currentIdentity).thenReturn(bunkerIdentity);
        when(bunkerSigner.getPublicKey).thenAnswer((_) async => account);
        when(() => bunkerSigner.signEvent(any())).thenAnswer(
          (call) =>
              localSigner.signEvent(call.positionalArguments.single as Event),
        );
        when(() => walletStore.read(account)).thenAnswer((_) async => null);
        when(() => client.signer).thenReturn(bunkerIdentity);
        when(() => client.writableRelays)
            .thenReturn(const ['wss://relay.example.com']);
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(account);
        when(
          () => client.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: account,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));

        final statusCompleter = Completer<AccountEnforcementStatus>();
        var fetchCalls = 0;
        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(auth),
            activeEnforcementPubkeyProvider.overrideWithValue(account),
            isProtectedMinorProvider.overrideWithValue(false),
            isAccountEnforcedProvider.overrideWith((_) => isEnforced),
            accountEnforcementStatusProvider.overrideWith((_) {
              fetchCalls++;
              return fetchCalls == 1
                  ? Future<AccountEnforcementStatus>.error(
                      Exception('initial error'),
                    )
                  : statusCompleter.future;
            }),
            isAppInForegroundProvider.overrideWithValue(true),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: account,
                  client: client,
                ),
              ),
            ),
          ],
        );
        try {
          container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});
          await tester.pump(Duration.zero);

          // User retries Account Status, but the retry fails/cancels.
          retryAccountEnforcementStatus(container);
          await tester.pump(Duration.zero);
          statusCompleter.completeError(Exception('user cancelled'));
          await tester.pump(Duration.zero);

          // A later background flip to enforced must NOT inherit the old grant.
          isEnforced = true;
          container.invalidate(isAccountEnforcedProvider);
          await tester.pump(Duration.zero);
          verifyNever(() => bunkerSigner.signEvent(any()));
        } finally {
          container.dispose();
        }
      },
    );

    testWidgets(
      'clears Account Status retry grant when backgrounded while the status '
      'fetch is still loading',
      (tester) async {
        final localSigner = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final account = (await localSigner.getPublicKey())!;
        final bunkerSigner = _MockBunkerSigner();
        final bunkerIdentity = BunkerNostrIdentity(
          pubkey: account,
          remoteSigner: bunkerSigner,
        );
        final client = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        var isInForeground = true;
        registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
        when(() => auth.currentPublicKeyHex).thenReturn(account);
        when(() => auth.currentIdentity).thenReturn(bunkerIdentity);
        when(bunkerSigner.getPublicKey).thenAnswer((_) async => account);
        when(() => bunkerSigner.signEvent(any())).thenAnswer(
          (call) =>
              localSigner.signEvent(call.positionalArguments.single as Event),
        );
        when(() => walletStore.read(account)).thenAnswer((_) async => null);
        when(() => client.signer).thenReturn(bunkerIdentity);
        when(() => client.writableRelays)
            .thenReturn(const ['wss://relay.example.com']);
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(account);
        when(
          () => client.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: account,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));

        final retryCompleter = Completer<AccountEnforcementStatus>();
        final resumeCompleter = Completer<AccountEnforcementStatus>();
        var fetchCalls = 0;
        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(auth),
            activeEnforcementPubkeyProvider.overrideWithValue(account),
            isProtectedMinorProvider.overrideWithValue(false),
            accountEnforcementStatusProvider.overrideWith((_) {
              fetchCalls++;
              if (fetchCalls == 1) {
                return Future<AccountEnforcementStatus>.error(
                  Exception('initial error'),
                );
              }
              return fetchCalls == 2
                  ? retryCompleter.future
                  : resumeCompleter.future;
            }),
            isAppInForegroundProvider.overrideWith((_) => isInForeground),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: account,
                  client: client,
                ),
              ),
            ),
          ],
        );
        try {
          container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});
          await tester.pump(Duration.zero);

          // User taps Account Status retry; status fetch enters AsyncLoading.
          retryAccountEnforcementStatus(container);
          await tester.pump(Duration.zero);

          // App backgrounds while status fetch is still loading.
          isInForeground = false;
          container.invalidate(isAppInForegroundProvider);
          await tester.pump(Duration.zero);

          // App resumes and triggers a non-interactive status refresh that
          // resolves to suspended; the pre-background grant must be gone.
          isInForeground = true;
          container
            ..invalidate(isAppInForegroundProvider)
            ..invalidate(accountEnforcementStatusProvider);
          await tester.pump(Duration.zero);
          resumeCompleter.complete(
            const AccountEnforcementStatus(
              kind: AccountEnforcementKind.suspended,
            ),
          );
          await tester.pump(Duration.zero);
          verifyNever(() => bunkerSigner.signEvent(any()));
        } finally {
          container.dispose();
        }
      },
    );

    testWidgets(
      'keeps Account Status retry grant through AsyncLoading until an '
      'enforced status resolves and completes retraction',
      (tester) async {
        final localSigner = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final account = (await localSigner.getPublicKey())!;
        final bunkerSigner = _MockBunkerSigner();
        final bunkerIdentity = BunkerNostrIdentity(
          pubkey: account,
          remoteSigner: bunkerSigner,
        );
        final client = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
        when(() => auth.currentPublicKeyHex).thenReturn(account);
        when(() => auth.currentIdentity).thenReturn(bunkerIdentity);
        when(bunkerSigner.getPublicKey).thenAnswer((_) async => account);
        when(() => bunkerSigner.signEvent(any())).thenAnswer(
          (call) =>
              localSigner.signEvent(call.positionalArguments.single as Event),
        );
        when(() => walletStore.read(account)).thenAnswer((_) async => null);
        when(() => client.signer).thenReturn(bunkerIdentity);
        when(() => client.writableRelays)
            .thenReturn(const ['wss://relay.example.com']);
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(account);
        when(
          () => client.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: account,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
        final published = <Event>[];
        when(
          () => client.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((invocation) async {
          final event = invocation.positionalArguments.first as Event;
          published.add(event);
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.example.com'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });

        final statusCompleter = Completer<AccountEnforcementStatus>();
        var fetchCalls = 0;
        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(auth),
            activeEnforcementPubkeyProvider.overrideWithValue(account),
            isProtectedMinorProvider.overrideWithValue(false),
            accountEnforcementStatusProvider.overrideWith((_) {
              fetchCalls++;
              return fetchCalls == 1
                  ? Future<AccountEnforcementStatus>.error(
                      Exception('initial error'),
                    )
                  : statusCompleter.future;
            }),
            isAppInForegroundProvider.overrideWithValue(true),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: account,
                  client: client,
                ),
              ),
            ),
          ],
        );
        try {
          container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});
          await tester.pump(Duration.zero);

          // User explicitly retries Account Status, which resolves to suspended
          // after AsyncLoading; retraction should complete interactively.
          retryAccountEnforcementStatus(container);
          await tester.pump(Duration.zero);
          statusCompleter.complete(
            const AccountEnforcementStatus(
              kind: AccountEnforcementKind.suspended,
            ),
          );
          await tester.pump(Duration.zero);
          expect(published, hasLength(1));
          expect(published.single.kind, WalletKind.deletion);
          verify(() => bunkerSigner.signEvent(any())).called(1);
        } finally {
          container.dispose();
        }
      },
    );

    testWidgets(
      'falls back to silent signing when backgrounded while an interactive '
      'retraction is awaiting readCurrentVersion, and stays silent on resume',
      (tester) async {
        final localSigner = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final account = (await localSigner.getPublicKey())!;
        final bunkerSigner = _MockBunkerSigner();
        final bunkerIdentity = BunkerNostrIdentity(
          pubkey: account,
          remoteSigner: bunkerSigner,
        );
        final client = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        var isInForeground = true;
        registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
        when(() => auth.currentPublicKeyHex).thenReturn(account);
        when(() => auth.currentIdentity).thenReturn(bunkerIdentity);
        when(bunkerSigner.getPublicKey).thenAnswer((_) async => account);
        when(() => bunkerSigner.signEvent(any())).thenAnswer(
          (call) =>
              localSigner.signEvent(call.positionalArguments.single as Event),
        );
        when(() => walletStore.read(account)).thenAnswer((_) async => null);
        when(() => client.signer).thenReturn(bunkerIdentity);
        when(() => client.writableRelays)
            .thenReturn(const ['wss://relay.example.com']);
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(account);

        final inFlightRead = Completer<CurrentVersionFailed>();
        var readCalls = 0;
        when(
          () => client.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: account,
          ),
        ).thenAnswer((_) {
          readCalls++;
          // First call is the initial background attempt; second call is the
          // explicit interactive retry held across backgrounding.
          return readCalls == 2
              ? inFlightRead.future
              : Future.value(const CurrentVersionFailed(noRelay: true));
        });
        final published = <Event>[];
        when(
          () => client.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((invocation) async {
          final event = invocation.positionalArguments.first as Event;
          published.add(event);
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.example.com'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });

        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(auth),
            activeEnforcementPubkeyProvider.overrideWithValue(account),
            isProtectedMinorProvider.overrideWithValue(false),
            isAccountEnforcedProvider.overrideWithValue(true),
            isAppInForegroundProvider.overrideWith((_) => isInForeground),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: account,
                  client: client,
                ),
              ),
            ),
          ],
        );
        try {
          container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});
          await tester.pump(Duration.zero);
          verifyNever(() => bunkerSigner.signEvent(any()));

          // Explicit retry starts interactive retraction, paused at relay read.
          retryAccountEnforcementStatus(container);
          await tester.pump(Duration.zero);
          expect(readCalls, 2);

          // App goes to background, then resumes without another explicit
          // retry, before readCurrentVersion settles.
          isInForeground = false;
          container.invalidate(isAppInForegroundProvider);
          await tester.pump(Duration.zero);

          isInForeground = true;
          container.invalidate(isAppInForegroundProvider);
          await tester.pump(Duration.zero);

          // Passive resume must not have prompted the signer.
          expect(published, isEmpty);
          verifyNever(() => bunkerSigner.signEvent(any()));

          // An explicit retry while the downgraded task is still in flight
          // bypasses the stale task (existing.canPrompt() == false) and starts
          // a fresh interactive attempt queued behind it.
          retryAccountEnforcementStatus(container);
          await tester.pump(Duration.zero);

          // Releasing the first task's relay read must not prompt for the
          // downgraded task; only the fresh foreground retry signs and
          // publishes once.
          inFlightRead.complete(const CurrentVersionFailed(noRelay: true));
          await tester.pump(Duration.zero);

          expect(readCalls, 3);
          expect(published, hasLength(1));
          expect(published.single.kind, WalletKind.deletion);
          verify(() => bunkerSigner.signEvent(any())).called(1);
        } finally {
          container.dispose();
        }
      },
    );

    testWidgets('completes two-step Lightning and NIP-61 retraction without repeating '
        'DELETE after backgrounding during NIP-98 approval', (tester) async {
      final localSigner = LocalNostrSigner(
        '1111111111111111111111111111111111111111111111111111111111111111',
      );
      final account = (await localSigner.getPublicKey())!;
      final bunkerSigner = _MockBunkerSigner();
      final bunkerIdentity = BunkerNostrIdentity(
        pubkey: account,
        remoteSigner: bunkerSigner,
      );
      final client = MockNostrClient();
      final walletStore = _MockWalletStore();
      final auth = _MockWalletAuthService();
      var isInForeground = true;
      var isEnforced = true;
      var deleteRequests = 0;
      final signedKinds = <int>[];
      Completer<void>? nip98Started;
      Completer<void>? releaseNip98;
      registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
      when(() => auth.currentPublicKeyHex).thenReturn(account);
      when(() => auth.currentIdentity).thenReturn(bunkerIdentity);
      when(() => client.hasKeys).thenReturn(true);
      when(() => client.publicKey).thenReturn(account);
      when(() => client.signer).thenReturn(bunkerSigner);
      when(() => client.writableRelays)
          .thenReturn(const ['wss://relay.example.com']);
      when(() => walletStore.read(account)).thenAnswer((_) async => null);
      when(bunkerSigner.getPublicKey).thenAnswer((_) async => account);
      when(() => bunkerSigner.signEvent(any())).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        signedKinds.add(event.kind);
        final pending = releaseNip98;
        if (event.kind == WalletKind.httpAuth && pending != null) {
          final started = nip98Started;
          if (started != null && !started.isCompleted) {
            started.complete();
          }
          await pending.future;
        }
        return localSigner.signEvent(event);
      });
      when(
        () => client.readCurrentVersion(
          kind: WalletKind.nutzapInfo,
          pubkey: account,
        ),
      ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
      final published = <Event>[];
      when(
        () => client.publishEventAwaitOk(
          any(),
          targetRelays: any(named: 'targetRelays'),
          canPublish: any(named: 'canPublish'),
        ),
      ).thenAnswer((invocation) async {
        final event = invocation.positionalArguments.first as Event;
        published.add(event);
        return PublishOutcome(
          eventId: event.id,
          acceptedBy: const ['wss://relay.example.com'],
          rejectedBy: const {},
          noResponseFrom: const [],
        );
      });

      final httpClient = MockClient((request) async {
        if (request.method == 'DELETE' &&
            request.url.path == '/api/lightning/wallet') {
          deleteRequests++;
          return http.Response('{}', 200);
        }
        return http.Response('not found', 404);
      });
      addTearDown(httpClient.close);

      final container = ProviderContainer(
        overrides: [
          currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
          authServiceProvider.overrideWithValue(auth),
          activeEnforcementPubkeyProvider.overrideWithValue(account),
          isProtectedMinorProvider.overrideWithValue(false),
          isAccountEnforcedProvider.overrideWith((_) => isEnforced),
          isAppInForegroundProvider.overrideWith((_) => isInForeground),
          walletLocalStoreProvider.overrideWithValue(walletStore),
          walletLightningAddressClientFactoryProvider.overrideWithValue(
            (pubkey, nostrClient) => LightningAddressClient(
              baseUrl: 'https://lightning.example.com',
              signer: nostrClient.signer,
              expectedAccountPubkey: pubkey,
              httpClient: httpClient,
            ),
          ),
          nostrSessionProvider.overrideWith(
            () => FixedNostrSession(
              NostrSessionReadiness.nostrReady(pubkey: account, client: client),
            ),
          ),
        ],
      );
      try {
        container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});
        await tester.pump(Duration.zero);
        // Background attempt stays silent.
        expect(deleteRequests, 0);
        expect(signedKinds, isEmpty);

        // First explicit retry starts NIP-98 approval in external signer.
        nip98Started = Completer<void>();
        releaseNip98 = Completer<void>();
        retryAccountEnforcementStatus(container);
        await tester.pump(Duration.zero);
        expect(nip98Started.isCompleted, isTrue);

        // Simulate Android external signer (Amber / bunker) backgrounding
        // Divine while the user approves NIP-98, then returning to foreground.
        isInForeground = false;
        container.invalidate(isAppInForegroundProvider);
        await tester.pump(Duration.zero);
        isInForeground = true;
        container.invalidate(isAppInForegroundProvider);
        await tester.pump(Duration.zero);

        // Approving NIP-98 finishes Step 1 DELETE, while Step 2 (kind 5)
        // degrades to silent in the invalidated foreground session.
        releaseNip98.complete();
        releaseNip98 = null;
        await tester.pump(Duration.zero);
        expect(deleteRequests, 1);
        expect(signedKinds, [WalletKind.httpAuth]);
        expect(published, isEmpty);
        expect(
          container.read(walletReceiveEndpointRetractionPendingProvider),
          isTrue,
        );

        // Second explicit retry via Account Status interactive retry helper:
        // skips the already-completed Lightning DELETE and proceeds directly
        // to signing and publishing kind 5.
        retryWalletReceiveEndpointRetractionInteractively(container);
        await tester.pump(Duration.zero);
        expect(deleteRequests, 1);
        expect(signedKinds, [WalletKind.httpAuth, WalletKind.deletion]);
        expect(published, hasLength(1));
        expect(published.single.kind, WalletKind.deletion);
        expect(
          container.read(walletReceiveEndpointRetractionPendingProvider),
          isFalse,
        );

        // Clearing enforcement resets Lightning tracking so a future
        // enforcement cycle retracts the Lightning address again.
        isEnforced = false;
        container.invalidate(isAccountEnforcedProvider);
        await tester.pump(Duration.zero);
        isEnforced = true;
        container.invalidate(isAccountEnforcedProvider);
        await tester.pump(Duration.zero);
        retryAccountEnforcementStatus(container);
        await tester.pump(Duration.zero);
        expect(deleteRequests, 2);
      } finally {
        container.dispose();
      }
    });

    testWidgets(
      'feed-only retraction drops late Lightning DELETE after restrictions '
      'clear while signer call is pending',
      (tester) async {
        final localSigner = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final account = (await localSigner.getPublicKey())!;
        final bunkerSigner = _MockBunkerSigner();
        final bunkerIdentity = BunkerNostrIdentity(
          pubkey: account,
          remoteSigner: bunkerSigner,
        );
        final client = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
        when(() => auth.currentPublicKeyHex).thenReturn(account);
        when(() => auth.currentIdentity).thenReturn(bunkerIdentity);
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(account);
        when(() => client.signer).thenReturn(bunkerSigner);
        when(() => client.writableRelays)
            .thenReturn(const ['wss://relay.example.com']);
        when(() => walletStore.hasLocalWallet(account))
            .thenAnswer((_) async => false);
        when(() => walletStore.read(account)).thenAnswer((_) async => null);
        when(bunkerSigner.getPublicKey).thenAnswer((_) async => account);

        final nip98Started = Completer<void>();
        final releaseNip98 = Completer<void>();
        when(() => bunkerSigner.signEvent(any())).thenAnswer((
          invocation,
        ) async {
          final event = invocation.positionalArguments.first as Event;
          if (event.kind == WalletKind.httpAuth && !nip98Started.isCompleted) {
            nip98Started.complete();
            await releaseNip98.future;
          }
          return localSigner.signEvent(event);
        });
        when(
          () => client.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: account,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
        final published = <Event>[];
        when(
          () => client.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((invocation) async {
          final event = invocation.positionalArguments.first as Event;
          published.add(event);
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.example.com'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });

        var deleteRequests = 0;
        final httpClient = MockClient((request) async {
          if (request.method == 'DELETE' &&
              request.url.path == '/api/lightning/wallet') {
            deleteRequests++;
            return http.Response('{}', 200);
          }
          return http.Response('not found', 404);
        });
        addTearDown(httpClient.close);

        var isEnforced = true;
        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(auth),
            activeEnforcementPubkeyProvider.overrideWithValue(account),
            isProtectedMinorProvider.overrideWithValue(false),
            isAccountEnforcedProvider.overrideWith((_) => isEnforced),
            isAppInForegroundProvider.overrideWithValue(true),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            walletLightningAddressClientFactoryProvider.overrideWithValue(
              (pubkey, nostrClient) => LightningAddressClient(
                baseUrl: 'https://lightning.example.com',
                signer: nostrClient.signer,
                expectedAccountPubkey: pubkey,
                httpClient: httpClient,
              ),
            ),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: account,
                  client: client,
                ),
              ),
            ),
          ],
        );
        try {
          container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});
          await tester.pump(Duration.zero);

          // Start interactive retraction and pause mid-NIP-98 signing.
          clearInteractions(client);
          retryAccountEnforcementStatus(container);
          await tester.pump(Duration.zero);
          expect(nip98Started.isCompleted, isTrue);

          // Restrictions lift while the external signer approval is in flight,
          // and the pending signer completes in the same turn (before any
          // Riverpod rebuild flush).
          isEnforced = false;
          container.invalidate(isAccountEnforcedProvider);
          releaseNip98.complete();
          await tester.pump(Duration.zero);
          expect(deleteRequests, 0);
          expect(published, isEmpty);
          verifyNever(
            () => client.readCurrentVersion(
              kind: any(named: 'kind'),
              pubkey: any(named: 'pubkey'),
            ),
          );
        } finally {
          container.dispose();
        }
      },
    );

    testWidgets(
      'feed-only retraction drops late Lightning DELETE after NostrClient is '
      'replaced for the same pubkey while signer call is pending',
      (tester) async {
        final localSigner = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final account = (await localSigner.getPublicKey())!;
        final staleSigner = _MockBunkerSigner();
        final freshSigner = _MockBunkerSigner();
        final bunkerIdentity = BunkerNostrIdentity(
          pubkey: account,
          remoteSigner: staleSigner,
        );
        final staleClient = MockNostrClient();
        final freshClient = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
        when(() => auth.currentPublicKeyHex).thenReturn(account);
        when(() => auth.currentIdentity).thenReturn(bunkerIdentity);
        for (final entry in [
          (staleClient, staleSigner),
          (freshClient, freshSigner),
        ]) {
          when(() => entry.$1.hasKeys).thenReturn(true);
          when(() => entry.$1.publicKey).thenReturn(account);
          when(() => entry.$1.signer).thenReturn(entry.$2);
          when(() => entry.$1.writableRelays)
              .thenReturn(const ['wss://relay.example.com']);
          when(entry.$2.getPublicKey).thenAnswer((_) async => account);
          when(
            () => entry.$1.readCurrentVersion(
              kind: WalletKind.nutzapInfo,
              pubkey: account,
            ),
          ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
        }
        when(() => walletStore.hasLocalWallet(account))
            .thenAnswer((_) async => false);
        when(() => walletStore.read(account)).thenAnswer((_) async => null);

        final staleNip98Started = Completer<void>();
        final releaseStaleNip98 = Completer<void>();
        when(() => staleSigner.signEvent(any())).thenAnswer((invocation) async {
          final event = invocation.positionalArguments.first as Event;
          if (event.kind == WalletKind.httpAuth &&
              !staleNip98Started.isCompleted) {
            staleNip98Started.complete();
            await releaseStaleNip98.future;
          }
          return localSigner.signEvent(event);
        });
        when(() => freshSigner.signEvent(any())).thenAnswer((invocation) async {
          final event = invocation.positionalArguments.first as Event;
          return localSigner.signEvent(event);
        });

        final stalePublished = <Event>[];
        when(
          () => staleClient.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((invocation) async {
          final event = invocation.positionalArguments.first as Event;
          stalePublished.add(event);
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.example.com'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });

        var staleDeletes = 0;
        var freshDeletes = 0;
        final staleHttp = MockClient((request) async {
          if (request.method == 'DELETE' &&
              request.url.path == '/api/lightning/wallet') {
            staleDeletes++;
            return http.Response('{}', 200);
          }
          return http.Response('not found', 404);
        });
        final freshHttp = MockClient((request) async {
          if (request.method == 'DELETE' &&
              request.url.path == '/api/lightning/wallet') {
            freshDeletes++;
            return http.Response('{}', 200);
          }
          return http.Response('not found', 404);
        });
        addTearDown(() {
          staleHttp.close();
          freshHttp.close();
        });

        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(auth),
            activeEnforcementPubkeyProvider.overrideWithValue(account),
            isProtectedMinorProvider.overrideWithValue(false),
            isAccountEnforcedProvider.overrideWithValue(true),
            isAppInForegroundProvider.overrideWithValue(true),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            walletLightningAddressClientFactoryProvider.overrideWithValue(
              (pubkey, nostrClient) => LightningAddressClient(
                baseUrl: 'https://lightning.example.com',
                signer: nostrClient.signer,
                expectedAccountPubkey: pubkey,
                httpClient: identical(nostrClient, staleClient)
                    ? staleHttp
                    : freshHttp,
              ),
            ),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: account,
                  client: staleClient,
                ),
              ),
            ),
          ],
        );
        try {
          container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});
          await tester.pump(Duration.zero);

          // Start interactive retraction on staleClient and pause mid-signing.
          clearInteractions(staleClient);
          retryAccountEnforcementStatus(container);
          await tester.pump(Duration.zero);
          expect(staleNip98Started.isCompleted, isTrue);

          // Replace NostrClient for the same pubkey and complete the stale
          // signer in the same turn (before any Riverpod rebuild flush).
          container
              .read(nostrSessionProvider.notifier)
              .update(
                NostrSessionReadiness.nostrReady(
                  pubkey: account,
                  client: freshClient,
                ),
              );
          releaseStaleNip98.complete();
          await tester.pump(Duration.zero);
          expect(staleDeletes, 0);
          expect(freshDeletes, 0);
          expect(stalePublished, isEmpty);
          verifyNever(
            () => staleClient.readCurrentVersion(
              kind: any(named: 'kind'),
              pubkey: any(named: 'pubkey'),
            ),
          );
        } finally {
          container.dispose();
        }
      },
    );

    testWidgets(
      'walletAccountCleanupProvider cancels an in-flight feed-only retraction '
      'before draining closingWallets',
      (tester) async {
        final localSigner = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final account = (await localSigner.getPublicKey())!;
        final bunkerSigner = _MockBunkerSigner();
        final bunkerIdentity = BunkerNostrIdentity(
          pubkey: account,
          remoteSigner: bunkerSigner,
        );
        final client = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
        when(() => auth.currentPublicKeyHex).thenReturn(account);
        when(() => auth.currentIdentity).thenReturn(bunkerIdentity);
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(account);
        when(() => client.signer).thenReturn(bunkerSigner);
        when(() => client.writableRelays)
            .thenReturn(const ['wss://relay.example.com']);
        when(() => walletStore.hasLocalWallet(account))
            .thenAnswer((_) async => false);
        when(() => walletStore.read(account)).thenAnswer((_) async => null);
        when(() => walletStore.delete(account)).thenAnswer((_) async {});
        when(bunkerSigner.getPublicKey).thenAnswer((_) async => account);

        final nip98Started = Completer<void>();
        final releaseNip98 = Completer<void>();
        when(() => bunkerSigner.signEvent(any())).thenAnswer((
          invocation,
        ) async {
          final event = invocation.positionalArguments.first as Event;
          if (event.kind == WalletKind.httpAuth && !nip98Started.isCompleted) {
            nip98Started.complete();
            await releaseNip98.future;
          }
          return localSigner.signEvent(event);
        });
        when(
          () => client.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: account,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
        final published = <Event>[];
        when(
          () => client.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((invocation) async {
          final event = invocation.positionalArguments.first as Event;
          published.add(event);
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.example.com'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });

        var deleteRequests = 0;
        final httpClient = MockClient((request) async {
          if (request.method == 'DELETE' &&
              request.url.path == '/api/lightning/wallet') {
            deleteRequests++;
            return http.Response('{}', 200);
          }
          return http.Response('not found', 404);
        });
        addTearDown(httpClient.close);

        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(auth),
            activeEnforcementPubkeyProvider.overrideWithValue(account),
            isProtectedMinorProvider.overrideWithValue(false),
            isAccountEnforcedProvider.overrideWithValue(true),
            isAppInForegroundProvider.overrideWithValue(true),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            walletLightningAddressClientFactoryProvider.overrideWithValue(
              (pubkey, nostrClient) => LightningAddressClient(
                baseUrl: 'https://lightning.example.com',
                signer: nostrClient.signer,
                expectedAccountPubkey: pubkey,
                httpClient: httpClient,
              ),
            ),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: account,
                  client: client,
                ),
              ),
            ),
          ],
        );
        try {
          container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});
          await tester.pump(Duration.zero);

          // Start interactive retraction and pause mid-NIP-98 signing.
          clearInteractions(client);
          retryAccountEnforcementStatus(container);
          await tester.pump(Duration.zero);
          expect(nip98Started.isCompleted, isTrue);

          // Permanent account deletion triggers cleanup while auth identity is
          // still present (mirroring AuthService._signOutNative order).
          final cleanupFuture = container.read(walletAccountCleanupProvider)(
            account,
          );
          await tester.pump(Duration.zero);

          // Completing the paused signer call must abort without sending
          // DELETE, kind 5, or a trailing relay read, then let cleanup wipe
          // local state.
          releaseNip98.complete();
          await cleanupFuture;
          await tester.pump(Duration.zero);

          expect(deleteRequests, 0);
          expect(published, isEmpty);
          verifyNever(
            () => client.readCurrentVersion(
              kind: any(named: 'kind'),
              pubkey: any(named: 'pubkey'),
            ),
          );
          verify(() => walletStore.delete(account)).called(1);
        } finally {
          container.dispose();
        }
      },
    );

    testWidgets(
      'active withdrawOnly repository drops late Lightning DELETE when '
      'restrictions clear without changing wallet access mode',
      (tester) async {
        final localSigner = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final account = (await localSigner.getPublicKey())!;
        final bunkerSigner = _MockBunkerSigner();
        final bunkerIdentity = BunkerNostrIdentity(
          pubkey: account,
          remoteSigner: bunkerSigner,
        );
        final client = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
        registerFallbackValue(WalletLocalState.empty(account));
        when(() => auth.currentPublicKeyHex).thenReturn(account);
        when(() => auth.currentIdentity).thenReturn(bunkerIdentity);
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(account);
        when(() => client.signer).thenReturn(bunkerSigner);
        when(() => client.writableRelays)
            .thenReturn(const ['wss://relay.example.com']);
        when(() => walletStore.hasLocalWallet(account))
            .thenAnswer((_) async => true);
        when(() => walletStore.read(account))
            .thenAnswer((_) async => WalletLocalState.empty(account));
        when(() => walletStore.write(any())).thenAnswer((_) async {});
        when(bunkerSigner.getPublicKey).thenAnswer((_) async => account);

        final nip98Started = Completer<void>();
        final releaseNip98 = Completer<void>();
        when(() => bunkerSigner.signEvent(any())).thenAnswer((
          invocation,
        ) async {
          final event = invocation.positionalArguments.first as Event;
          if (event.kind == WalletKind.httpAuth && !nip98Started.isCompleted) {
            nip98Started.complete();
            await releaseNip98.future;
          }
          return localSigner.signEvent(event);
        });
        when(
          () => client.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: account,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
        when(() => client.readEvents(any(), useCache: any(named: 'useCache')))
            .thenAnswer(
              (_) async =>
                  const QueryResult(events: [], endedBy: QueryEnd.complete),
            );
        final published = <Event>[];
        when(
          () => client.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((invocation) async {
          final event = invocation.positionalArguments.first as Event;
          published.add(event);
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.example.com'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });

        var deleteRequests = 0;
        final httpClient = MockClient((request) async {
          if (request.method == 'DELETE' &&
              request.url.path == '/api/lightning/wallet') {
            deleteRequests++;
            return http.Response('{}', 200);
          }
          return http.Response('not found', 404);
        });
        addTearDown(httpClient.close);

        var isMinor = true;
        var isMinorCleared = false;
        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(auth),
            activeEnforcementPubkeyProvider.overrideWithValue(account),
            isProtectedMinorProvider.overrideWith((_) => isMinor),
            protectedMinorStatusProvider.overrideWith(
              (_) => ProtectedMinorStatus.protected(),
            ),
            protectedMinorClearanceProvider.overrideWith((_) => isMinorCleared),
            isAccountEnforcedProvider.overrideWithValue(false),
            isAccountEnforcementClearedProvider.overrideWithValue(false),
            isAppInForegroundProvider.overrideWithValue(true),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            walletLightningAddressClientFactoryProvider.overrideWithValue(
              (pubkey, nostrClient) => LightningAddressClient(
                baseUrl: 'https://lightning.example.com',
                signer: nostrClient.signer,
                expectedAccountPubkey: pubkey,
                httpClient: httpClient,
              ),
            ),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: account,
                  client: client,
                ),
              ),
            ),
          ],
        );
        try {
          container.listen(walletRepositoryProvider, (_, _) {});
          container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});
          await tester.pump(Duration.zero);
          await tester.pump(Duration.zero);

          final initialRepo = container.read(walletRepositoryProvider);
          expect(
            container.read(walletAccessModeProvider),
            WalletAccessMode.withdrawOnly,
          );
          expect(initialRepo.isEnabled, isTrue);

          // Start interactive retraction on the active withdrawOnly repo.
          clearInteractions(client);
          retryWalletReceiveEndpointRetractionInteractively(container);
          await tester.pump(Duration.zero);
          expect(nip98Started.isCompleted, isTrue);

          // Minor status clears while enforcement clearance is still pending:
          // walletAccessMode remains withdrawOnly so initialRepo stays mounted.
          isMinor = false;
          isMinorCleared = true;
          container.invalidate(isProtectedMinorProvider);
          container.invalidate(protectedMinorClearanceProvider);
          await tester.pump(Duration.zero);
          expect(
            container.read(walletAccessModeProvider),
            WalletAccessMode.withdrawOnly,
          );
          expect(
            identical(container.read(walletRepositoryProvider), initialRepo),
            isTrue,
          );

          // Completing the delayed signer call must not send DELETE or kind 5
          // or issue a trailing relay read.
          releaseNip98.complete();
          await tester.pump(Duration.zero);
          expect(deleteRequests, 0);
          expect(published, isEmpty);
          verifyNever(
            () => client.readCurrentVersion(
              kind: any(named: 'kind'),
              pubkey: any(named: 'pubkey'),
            ),
          );
        } finally {
          container.dispose();
        }
      },
    );

    testWidgets(
      'repeated interactive retry in the same foreground session joins the '
      'in-flight signer prompt instead of cancelling or double-prompting',
      (tester) async {
        final localSigner = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final account = (await localSigner.getPublicKey())!;
        final bunkerSigner = _MockBunkerSigner();
        final bunkerIdentity = BunkerNostrIdentity(
          pubkey: account,
          remoteSigner: bunkerSigner,
        );
        final client = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
        when(() => auth.currentPublicKeyHex).thenReturn(account);
        when(() => auth.currentIdentity).thenReturn(bunkerIdentity);
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(account);
        when(() => client.signer).thenReturn(bunkerSigner);
        when(() => client.writableRelays)
            .thenReturn(const ['wss://relay.example.com']);
        when(() => walletStore.hasLocalWallet(account))
            .thenAnswer((_) async => false);
        when(() => walletStore.read(account)).thenAnswer((_) async => null);
        when(bunkerSigner.getPublicKey).thenAnswer((_) async => account);

        final signedKinds = <int>[];
        final nip98Started = Completer<void>();
        final releaseNip98 = Completer<void>();
        when(() => bunkerSigner.signEvent(any())).thenAnswer((
          invocation,
        ) async {
          final event = invocation.positionalArguments.first as Event;
          signedKinds.add(event.kind);
          if (event.kind == WalletKind.httpAuth && !nip98Started.isCompleted) {
            nip98Started.complete();
            await releaseNip98.future;
          }
          return localSigner.signEvent(event);
        });
        when(
          () => client.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: account,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
        final published = <Event>[];
        when(
          () => client.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((invocation) async {
          final event = invocation.positionalArguments.first as Event;
          published.add(event);
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.example.com'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });

        var deleteRequests = 0;
        final httpClient = MockClient((request) async {
          if (request.method == 'DELETE' &&
              request.url.path == '/api/lightning/wallet') {
            deleteRequests++;
            return http.Response('{}', 200);
          }
          return http.Response('not found', 404);
        });
        addTearDown(httpClient.close);

        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(auth),
            activeEnforcementPubkeyProvider.overrideWithValue(account),
            isProtectedMinorProvider.overrideWithValue(false),
            isAccountEnforcedProvider.overrideWithValue(true),
            isAppInForegroundProvider.overrideWithValue(true),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            walletLightningAddressClientFactoryProvider.overrideWithValue(
              (pubkey, nostrClient) => LightningAddressClient(
                baseUrl: 'https://lightning.example.com',
                signer: nostrClient.signer,
                expectedAccountPubkey: pubkey,
                httpClient: httpClient,
              ),
            ),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: account,
                  client: client,
                ),
              ),
            ),
          ],
        );
        try {
          container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});
          await tester.pump(Duration.zero);

          // First interactive retry starts NIP-98 approval.
          retryWalletReceiveEndpointRetractionInteractively(container);
          await tester.pump(Duration.zero);
          expect(nip98Started.isCompleted, isTrue);

          // Second tap in the same foreground session must join the live
          // in-flight prompt rather than cancelling or double-prompting.
          retryWalletReceiveEndpointRetractionInteractively(container);
          await tester.pump(Duration.zero);
          expect(signedKinds, [WalletKind.httpAuth]);

          // Approving the first prompt completes both DELETE and kind 5 once.
          releaseNip98.complete();
          await tester.pump(Duration.zero);
          expect(deleteRequests, 1);
          expect(signedKinds, [WalletKind.httpAuth, WalletKind.deletion]);
          expect(published, hasLength(1));
          expect(published.single.kind, WalletKind.deletion);
          expect(
            container.read(walletReceiveEndpointRetractionPendingProvider),
            isFalse,
          );
        } finally {
          container.dispose();
        }
      },
    );

    testWidgets(
      'AccountStatusScreen retry button triggers interactive retraction for '
      'a protected minor whose wallet access is disabled',
      (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final localSigner = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final account = (await localSigner.getPublicKey())!;
        final bunkerSigner = _MockBunkerSigner();
        final bunkerIdentity = BunkerNostrIdentity(
          pubkey: account,
          remoteSigner: bunkerSigner,
        );
        final client = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
        when(() => auth.currentPublicKeyHex).thenReturn(account);
        when(() => auth.currentIdentity).thenReturn(bunkerIdentity);
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(account);
        when(() => client.signer).thenReturn(bunkerSigner);
        when(() => client.writableRelays)
            .thenReturn(const ['wss://relay.example.com']);
        when(() => walletStore.hasLocalWallet(account))
            .thenAnswer((_) async => false);
        when(() => walletStore.read(account)).thenAnswer((_) async => null);
        when(bunkerSigner.getPublicKey).thenAnswer((_) async => account);
        when(() => bunkerSigner.signEvent(any())).thenAnswer((invocation) {
          final event = invocation.positionalArguments.first as Event;
          return localSigner.signEvent(event);
        });
        when(
          () => client.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: account,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
        final published = <Event>[];
        when(
          () => client.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((invocation) async {
          final event = invocation.positionalArguments.first as Event;
          published.add(event);
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.example.com'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });

        tester.view.physicalSize = const Size(1080, 2600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        var statusFetches = 0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentAuthStateProvider.overrideWithValue(
                AuthState.authenticated,
              ),
              authServiceProvider.overrideWithValue(auth),
              activeEnforcementPubkeyProvider.overrideWithValue(account),
              accountEnforcementStatusProvider.overrideWith((ref) async {
                statusFetches++;
                return const AccountEnforcementStatus(
                  kind: AccountEnforcementKind.noRestrictionReported,
                );
              }),
              isProtectedMinorProvider.overrideWithValue(true),
              protectedMinorStatusProvider.overrideWith(
                (_) => ProtectedMinorStatus.protected(),
              ),
              protectedMinorClearanceProvider.overrideWithValue(false),
              isAccountEnforcedProvider.overrideWithValue(false),
              isAppInForegroundProvider.overrideWithValue(true),
              walletLocalStoreProvider.overrideWithValue(walletStore),
              nostrSessionProvider.overrideWith(
                () => FixedNostrSession(
                  NostrSessionReadiness.nostrReady(
                    pubkey: account,
                    client: client,
                  ),
                ),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: AccountStatusScreen(),
            ),
          ),
        );
        // Mirror app_side_effects.dart mounting the root retraction provider.
        final container = ProviderScope.containerOf(
          tester.element(find.byType(AccountStatusScreen)),
        );
        container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});
        await tester.pumpAndSettle();

        expect(
          container.read(walletAccessModeProvider),
          WalletAccessMode.disabled,
        );
        // Silent background retraction failed, so data state exposes Retry.
        expect(published, isEmpty);
        verifyNever(() => bunkerSigner.signEvent(any()));
        expect(find.text(l10n.accountStatusRetry), findsOneWidget);

        // Tapping Retry completes interactive retraction without refetching
        // enforcement status, and hides the button once retraction succeeds.
        final fetchesBeforeRetry = statusFetches;
        await tester.tap(find.text(l10n.accountStatusRetry));
        await tester.pumpAndSettle();

        expect(statusFetches, fetchesBeforeRetry);
        expect(published, hasLength(1));
        expect(published.single.kind, WalletKind.deletion);
        verify(() => bunkerSigner.signEvent(any())).called(1);
        expect(find.text(l10n.accountStatusRetry), findsNothing);
      },
    );

    testWidgets(
      'never transfers an Account Status retry grant across an account switch',
      (tester) async {
        final signerA = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final signerB = LocalNostrSigner(
          '2222222222222222222222222222222222222222222222222222222222222222',
        );
        final accountA = (await signerA.getPublicKey())!;
        final accountB = (await signerB.getPublicKey())!;
        final bunkerSignerB = _MockBunkerSigner();
        final bunkerIdentityB = BunkerNostrIdentity(
          pubkey: accountB,
          remoteSigner: bunkerSignerB,
        );
        final clientB = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        final activeSessionPubkey = accountB;
        var activeEnforcementPubkey = accountA;
        registerFallbackValue(Event(accountB, WalletKind.deletion, [], ''));
        when(() => auth.currentPublicKeyHex)
            .thenAnswer((_) => activeSessionPubkey);
        when(() => auth.currentIdentity).thenReturn(bunkerIdentityB);
        when(bunkerSignerB.getPublicKey).thenAnswer((_) async => accountB);
        when(() => bunkerSignerB.signEvent(any())).thenAnswer(
          (call) => signerB.signEvent(call.positionalArguments.single as Event),
        );
        when(() => walletStore.read(accountB)).thenAnswer((_) async => null);
        when(() => clientB.signer).thenReturn(bunkerIdentityB);
        when(() => clientB.writableRelays)
            .thenReturn(const ['wss://relay.example.com']);
        when(() => clientB.hasKeys).thenReturn(true);
        when(() => clientB.publicKey).thenReturn(accountB);
        when(
          () => clientB.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: accountB,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));

        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(auth),
            activeEnforcementPubkeyProvider.overrideWith(
              (_) => activeEnforcementPubkey,
            ),
            isProtectedMinorProvider.overrideWithValue(false),
            isAccountEnforcedProvider.overrideWithValue(true),
            isAppInForegroundProvider.overrideWithValue(true),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: activeSessionPubkey,
                  client: clientB,
                ),
              ),
            ),
          ],
        );
        try {
          container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});
          await tester.pump(Duration.zero);

          // Account A triggers Account Status retry while session is switching
          // to B.
          retryAccountEnforcementStatus(container);
          await tester.pump(Duration.zero);

          // Once enforcement catches up to Account B, B must stay silent.
          activeEnforcementPubkey = accountB;
          container.invalidate(activeEnforcementPubkeyProvider);
          await tester.pump(Duration.zero);
          verifyNever(() => bunkerSignerB.signEvent(any()));
        } finally {
          container.dispose();
        }
      },
    );

    test(
      'stays disabled while the session and the enforcement status belong to '
      'different accounts',
      () {
        final client = MockNostrClient();
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(pubkey);
        // During an account switch the Nostr session can already be the new
        // account while the cleared status still describes the old one.
        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            activeEnforcementPubkeyProvider.overrideWithValue(otherPubkey),
            isProtectedMinorProvider.overrideWithValue(false),
            protectedMinorClearanceProvider.overrideWithValue(true),
            isAccountEnforcedProvider.overrideWithValue(false),
            isAccountEnforcementClearedProvider.overrideWithValue(true),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: pubkey,
                  client: client,
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        expect(
          container.read(walletAccessModeProvider),
          WalletAccessMode.disabled,
        );
      },
    );

    testWidgets(
      'notifies pending retraction listeners and schedules 2-minute retry '
      'when a shared attempt fails after a background/resume rebuild',
      (tester) async {
        final localSigner = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final account = (await localSigner.getPublicKey())!;
        final bunkerSigner = _MockBunkerSigner();
        final bunkerIdentity = BunkerNostrIdentity(
          pubkey: account,
          remoteSigner: bunkerSigner,
        );
        final client = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
        when(() => auth.currentPublicKeyHex).thenReturn(account);
        when(() => auth.currentIdentity).thenReturn(bunkerIdentity);
        when(bunkerSigner.getPublicKey).thenAnswer((_) async => account);
        when(() => walletStore.read(account)).thenAnswer((_) async => null);
        when(() => client.signer).thenReturn(bunkerIdentity);
        when(() => client.writableRelays)
            .thenReturn(const ['wss://relay.example.com']);
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(account);

        final firstRead = Completer<CurrentVersionRead>();
        var readCalls = 0;
        when(
          () => client.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: account,
          ),
        ).thenAnswer((_) {
          readCalls++;
          if (readCalls == 1) return firstRead.future;
          return Future<CurrentVersionRead>.value(
            const CurrentVersionFailed(noRelay: true),
          );
        });

        var isInForeground = true;
        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(auth),
            activeEnforcementPubkeyProvider.overrideWithValue(account),
            isProtectedMinorProvider.overrideWithValue(false),
            isAccountEnforcedProvider.overrideWithValue(true),
            isAppInForegroundProvider.overrideWith((_) => isInForeground),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: account,
                  client: client,
                ),
              ),
            ),
          ],
        );
        try {
          final pendingEvents = <bool>[];
          container
            ..listen(walletReceiveEndpointRetractionProvider, (_, _) {})
            ..listen(
              walletReceiveEndpointRetractionPendingProvider,
              (_, next) => pendingEvents.add(next),
              fireImmediately: true,
            );
          await tester.pump(Duration.zero);
          expect(readCalls, 1);
          expect(pendingEvents, [false]);

          // Background and resume while the first attempt is still awaiting
          // readCurrentVersion; build #1 is now unmounted and build #2 joins
          // the same in-flight attempt.
          isInForeground = false;
          container.invalidate(isAppInForegroundProvider);
          await tester.pump(Duration.zero);
          isInForeground = true;
          container.invalidate(isAppInForegroundProvider);
          await tester.pump(Duration.zero);
          expect(readCalls, 1);

          // Completing the shared attempt with a failure (silent NIP-46 signer
          // returns null -> CashuException) must still notify the active
          // pending listener AND schedule the 2-minute retry timer.
          firstRead.complete(const CurrentVersionFailed(noRelay: true));
          await tester.pump(Duration.zero);
          expect(
            pendingEvents,
            contains(true),
            reason:
                'mounted build #2 must bump the pending revision even when '
                'unmounted build #1 caught the failure first',
          );

          await tester.pump(const Duration(minutes: 2));
          await tester.pump(Duration.zero);
          expect(
            readCalls,
            2,
            reason: 'mounted build #2 must schedule the 2-minute retry timer',
          );
        } finally {
          container.dispose();
        }
      },
    );

    testWidgets(
      'WalletScreen withdraw-only refresh triggers interactive NIP-46 '
      'endpoint retraction',
      (tester) async {
        final localSigner = LocalNostrSigner(
          '1111111111111111111111111111111111111111111111111111111111111111',
        );
        final account = (await localSigner.getPublicKey())!;
        final bunkerSigner = _MockBunkerSigner();
        final bunkerIdentity = BunkerNostrIdentity(
          pubkey: account,
          remoteSigner: bunkerSigner,
        );
        final client = MockNostrClient();
        final walletStore = _MockWalletStore();
        final auth = _MockWalletAuthService();
        registerFallbackValue(Event(account, WalletKind.deletion, [], ''));
        registerFallbackValue(WalletLocalState.empty(account));
        when(() => auth.currentPublicKeyHex).thenReturn(account);
        when(() => auth.currentIdentity).thenReturn(bunkerIdentity);
        when(bunkerSigner.getPublicKey).thenAnswer((_) async => account);
        when(() => bunkerSigner.signEvent(any())).thenAnswer(
          (call) => localSigner.signEvent(
            call.positionalArguments.single as Event,
          ),
        );
        when(() => walletStore.hasLocalWallet(account))
            .thenAnswer((_) async => true);
        when(() => walletStore.read(account))
            .thenAnswer((_) async => WalletLocalState.empty(account));
        when(() => walletStore.write(any())).thenAnswer((_) async {});
        when(() => client.signer).thenReturn(bunkerIdentity);
        when(() => client.writableRelays)
            .thenReturn(const ['wss://relay.example.com']);
        when(() => client.hasKeys).thenReturn(true);
        when(() => client.publicKey).thenReturn(account);
        when(
          () => client.readCurrentVersion(
            kind: WalletKind.nutzapInfo,
            pubkey: account,
          ),
        ).thenAnswer((_) async => const CurrentVersionFailed(noRelay: true));
        final published = <Event>[];
        when(
          () => client.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            canPublish: any(named: 'canPublish'),
          ),
        ).thenAnswer((invocation) async {
          final event = invocation.positionalArguments.first as Event;
          published.add(event);
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.example.com'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });

        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(auth),
            activeEnforcementPubkeyProvider.overrideWithValue(account),
            isProtectedMinorProvider.overrideWithValue(false),
            protectedMinorClearanceProvider.overrideWithValue(true),
            isAccountEnforcedProvider.overrideWithValue(true),
            isAccountEnforcementClearedProvider.overrideWithValue(false),
            isAppInForegroundProvider.overrideWithValue(true),
            walletLocalStoreProvider.overrideWithValue(walletStore),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: account,
                  client: client,
                ),
              ),
            ),
          ],
        );
        try {
          container.listen(walletReceiveEndpointRetractionProvider, (_, _) {});
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                theme: VineTheme.theme,
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: const WalletScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Passive background retraction stays silent for NIP-46 accounts.
          verifyNever(() => bunkerSigner.signEvent(any()));
          expect(published, isEmpty);

          // Explicitly refreshing the withdraw-only WalletScreen triggers one
          // user-approved interactive retraction signing attempt.
          await tester.tap(find.bySemanticsLabel('Refresh wallet'));
          await tester.pumpAndSettle();

          expect(published, hasLength(1));
          expect(published.single.kind, WalletKind.deletion);
          verify(() => bunkerSigner.signEvent(any())).called(1);
        } finally {
          container.dispose();
        }
      },
    );
  });

  group('resolveWalletAccessMode & shouldRetractWalletReceiveEndpoints', () {
    test('returns disabled when signed out or Nostr session is not ready', () {
      expect(
        resolveWalletAccessMode(
          isAuthenticated: false,
          isNostrSessionReady: true,
          isProtectedMinor: false,
          isProtectedMinorCleared: true,
          hasLocalWallet: true,
          isEnforcementCleared: true,
          isAccountEnforced: false,
        ),
        WalletAccessMode.disabled,
      );
      expect(
        resolveWalletAccessMode(
          isAuthenticated: true,
          isNostrSessionReady: false,
          isProtectedMinor: false,
          isProtectedMinorCleared: true,
          hasLocalWallet: true,
          isEnforcementCleared: true,
          isAccountEnforced: false,
        ),
        WalletAccessMode.disabled,
      );
    });

    test('confirmed protected minor gets withdrawOnly with local wallet and '
        'disabled without, and retracts receive endpoints in both cases', () {
      expect(
        resolveWalletAccessMode(
          isAuthenticated: true,
          isNostrSessionReady: true,
          isProtectedMinor: true,
          isProtectedMinorCleared: false,
          hasLocalWallet: false,
          isEnforcementCleared: true,
          isAccountEnforced: false,
        ),
        WalletAccessMode.disabled,
      );
      expect(
        resolveWalletAccessMode(
          isAuthenticated: true,
          isNostrSessionReady: true,
          isProtectedMinor: true,
          isProtectedMinorCleared: false,
          hasLocalWallet: true,
          isEnforcementCleared: true,
          isAccountEnforced: false,
        ),
        WalletAccessMode.withdrawOnly,
      );
      expect(
        shouldRetractWalletReceiveEndpoints(
          isAuthenticated: true,
          isNostrSessionReady: true,
          isProtectedMinor: true,
          isAccountEnforced: false,
        ),
        isTrue,
      );
    });

    test('unknown minor clearance fails closed to disabled even with local '
        'wallet', () {
      expect(
        resolveWalletAccessMode(
          isAuthenticated: true,
          isNostrSessionReady: true,
          isProtectedMinor: false,
          isProtectedMinorCleared: false,
          hasLocalWallet: true,
          isEnforcementCleared: true,
          isAccountEnforced: false,
        ),
        WalletAccessMode.disabled,
      );
    });

    test('enforced account gets withdrawOnly and retracts endpoints; '
        'unconfirmed startup enforcement never enters full mode', () {
      expect(
        resolveWalletAccessMode(
          isAuthenticated: true,
          isNostrSessionReady: true,
          isProtectedMinor: false,
          isProtectedMinorCleared: true,
          hasLocalWallet: false,
          isEnforcementCleared: false,
          isAccountEnforced: true,
        ),
        WalletAccessMode.withdrawOnly,
      );
      expect(
        shouldRetractWalletReceiveEndpoints(
          isAuthenticated: true,
          isNostrSessionReady: true,
          isProtectedMinor: false,
          isAccountEnforced: true,
        ),
        isTrue,
      );

      // Before Funnelcake answers on startup: never full mode.
      expect(
        resolveWalletAccessMode(
          isAuthenticated: true,
          isNostrSessionReady: true,
          isProtectedMinor: false,
          isProtectedMinorCleared: true,
          hasLocalWallet: false,
          isEnforcementCleared: false,
          isAccountEnforced: false,
        ),
        WalletAccessMode.disabled,
      );
      expect(
        resolveWalletAccessMode(
          isAuthenticated: true,
          isNostrSessionReady: true,
          isProtectedMinor: false,
          isProtectedMinorCleared: true,
          hasLocalWallet: true,
          isEnforcementCleared: false,
          isAccountEnforced: false,
        ),
        WalletAccessMode.withdrawOnly,
      );
      expect(
        shouldRetractWalletReceiveEndpoints(
          isAuthenticated: true,
          isNostrSessionReady: true,
          isProtectedMinor: false,
          isAccountEnforced: false,
        ),
        isFalse,
      );
    });

    test('cleared non-enforced adult gets full access without retraction', () {
      expect(
        resolveWalletAccessMode(
          isAuthenticated: true,
          isNostrSessionReady: true,
          isProtectedMinor: false,
          isProtectedMinorCleared: true,
          hasLocalWallet: false,
          isEnforcementCleared: true,
          isAccountEnforced: false,
        ),
        WalletAccessMode.full,
      );
      expect(
        shouldRetractWalletReceiveEndpoints(
          isAuthenticated: true,
          isNostrSessionReady: true,
          isProtectedMinor: false,
          isAccountEnforced: false,
        ),
        isFalse,
      );
    });
  });

  group('evaluateWalletDeletionBlock', () {
    test('returns null when local store and repository are empty', () async {
      final store = InMemoryWalletLocalStore();
      final block = await evaluateWalletDeletionBlock(
        pubkey: pubkey,
        localStore: store,
      );
      expect(block, isNull);
    });

    test(
      'returns hasBalance with exact sats when local proofs exist',
      () async {
        final store = InMemoryWalletLocalStore();
        await store.write(
          WalletLocalState.fromJson(<String, dynamic>{
            'accountPubkey': pubkey,
            'mints': const ['https://mint.example.com'],
            'proofsByBucket': <String, dynamic>{
              WalletLocalState.bucketKey(
                'https://mint.example.com',
                'sat',
              ): const <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': '009a1f293253e41e',
                  'amount': 21,
                  'secret': 'secret-1',
                  'C': '021111111111111111111111111111111111111111111111111111111111111111',
                },
              ],
            },
          }),
        );
        final block = await evaluateWalletDeletionBlock(
          pubkey: pubkey,
          localStore: store,
        );
        expect(
          block,
          const WalletAccountDeletionBlock(
            reason: WalletAccountDeletionBlockReason.hasBalance,
            balanceSats: 21,
          ),
        );
      },
    );

    test('keeps other units separate from the satoshi balance', () async {
      final store = InMemoryWalletLocalStore();
      final backup = WalletLocalState.fromJson(const <String, dynamic>{
        'accountPubkey': pubkey,
        'proofsByBucket': {
          'https://mint.example.com|sat': [
            {
              'id': '009a1f293253e41e',
              'amount': 21,
              'secret': 'test-sat',
              'C': '021111111111111111111111111111111111111111111111111111111111111111',
            },
          ],
          'https://mint.example.com|usd': [
            {
              'id': '009a1f293253e41e',
              'amount': 100,
              'secret': 'test-usd',
              'C': '021111111111111111111111111111111111111111111111111111111111111111',
            },
          ],
        },
      });
      await store.write(backup);

      final block = await evaluateWalletDeletionBlock(
        pubkey: pubkey,
        localStore: store,
      );

      expect(
        block,
        const WalletAccountDeletionBlock(
          reason: WalletAccountDeletionBlockReason.hasBalance,
          balanceSats: 21,
          otherBalances: {'usd': 100},
        ),
      );
    });

    test('refreshes repository and blocks on live snapshot balance even when '
        'local store is empty', () async {
      final store = InMemoryWalletLocalStore();
      final repo = _FakeDeletionWalletRepository(
        initialSnapshot: const WalletSnapshot(
          isEnabled: true,
          isInitialized: true,
        ),
        refreshedSnapshot: const WalletSnapshot(
          isEnabled: true,
          isInitialized: true,
          balances: [
            WalletUnitBalance(
              mintUrl: 'https://mint.example.com',
              unit: 'sat',
              amount: 144,
              proofCount: 2,
            ),
          ],
        ),
      );

      final block = await evaluateWalletDeletionBlock(
        pubkey: pubkey,
        localStore: store,
        repository: repo,
      );

      expect(repo.refreshCalls, 1);
      expect(
        block,
        const WalletAccountDeletionBlock(
          reason: WalletAccountDeletionBlockReason.hasBalance,
          balanceSats: 144,
        ),
      );
    });

    test(
      'warns about both unexpired and expired but unreconciled deposits',
      () async {
        final store = InMemoryWalletLocalStore();
        final now = DateTime.utc(2026, 12, 14, 12);
        final nowSec = now.millisecondsSinceEpoch ~/ 1000;

        await store.write(
          WalletLocalState(
            accountPubkey: pubkey,
            activeDepositQuotes: [
              DepositQuote(
                mintUrl: 'https://mint.example.com',
                quoteId: 'q-live',
                bolt11: 'lnbc100n1ptest',
                amountSats: 50,
                unit: 'sat',
                expiresAt: nowSec + 600,
              ),
            ],
          ),
        );
        final liveBlock = await evaluateWalletDeletionBlock(
          pubkey: pubkey,
          localStore: store,
          clock: () => now,
        );
        expect(
          liveBlock,
          const WalletAccountDeletionBlock(
            reason: WalletAccountDeletionBlockReason.hasPendingDeposit,
            pendingDepositSats: 50,
            pendingDeposits: 1,
          ),
        );

        await store.write(
          WalletLocalState(
            accountPubkey: pubkey,
            activeDepositQuotes: [
              DepositQuote(
                mintUrl: 'https://mint.example.com',
                quoteId: 'q-expired',
                bolt11: 'lnbc100n1ptest',
                amountSats: 50,
                unit: 'sat',
                expiresAt: nowSec - 60,
              ),
            ],
          ),
        );
        final expiredBlock = await evaluateWalletDeletionBlock(
          pubkey: pubkey,
          localStore: store,
          clock: () => now,
        );
        expect(
          expiredBlock,
          const WalletAccountDeletionBlock(
            reason: WalletAccountDeletionBlockReason.hasPendingRecovery,
            pendingDepositSats: 50,
            pendingDeposits: 1,
          ),
        );
      },
    );

    test('warns when a known wallet could not be reconciled', () async {
      final store = InMemoryWalletLocalStore();
      final repository = _FakeDeletionWalletRepository(
        initialSnapshot: const WalletSnapshot(
          isEnabled: true,
          isInitialized: true,
        ),
        refreshError: StateError('Relay unavailable'),
      );

      final block = await evaluateWalletDeletionBlock(
        pubkey: pubkey,
        localStore: store,
        repository: repository,
      );

      expect(
        block,
        const WalletAccountDeletionBlock(
          reason: WalletAccountDeletionBlockReason.hasPendingRecovery,
          hasUncertainWallet: true,
        ),
      );
    });

    test('detects a new balance even with an already pending export', () async {
      final store = InMemoryWalletLocalStore();
      await store.write(
        const WalletLocalState(
          accountPubkey: pubkey,
          pendingExportedToken: 'cashuB_unclaimed',
        ),
      );
      final initial = await evaluateWalletDeletionBlock(
        pubkey: pubkey,
        localStore: store,
      );
      final repo = _FakeDeletionWalletRepository(
        initialSnapshot: const WalletSnapshot(
          isEnabled: true,
          isInitialized: true,
        ),
        refreshedSnapshot: const WalletSnapshot(
          isEnabled: true,
          isInitialized: true,
          balances: [
            WalletUnitBalance(
              mintUrl: 'https://mint.example.com',
              unit: 'sat',
              amount: 52,
              proofCount: 1,
            ),
          ],
        ),
      );

      final updated = await evaluateWalletDeletionBlock(
        pubkey: pubkey,
        localStore: store,
        repository: repo,
      );

      expect(updated?.reason, initial?.reason);
      expect(updated?.balanceSats, 52);
      expect(updated, isNot(initial));
    });

    test(
      'returns hasPendingExport when an exported token is pending',
      () async {
        final store = InMemoryWalletLocalStore();
        await store.write(
          const WalletLocalState(
            accountPubkey: pubkey,
            pendingExportedToken: 'cashuB_unclaimed',
          ),
        );
        final block = await evaluateWalletDeletionBlock(
          pubkey: pubkey,
          localStore: store,
        );
        expect(
          block,
          const WalletAccountDeletionBlock(
            reason: WalletAccountDeletionBlockReason.hasPendingExport,
            hasPendingExport: true,
          ),
        );
      },
    );

    test(
      'returns hasPendingRecovery when WAL has unsettled operations',
      () async {
        final store = InMemoryWalletLocalStore();
        await store.write(
          const WalletLocalState(
            accountPubkey: pubkey,
            pendingOperations: [
              PendingMintOperation(
                id: 'op-1',
                kind: PendingOperationKind.melt,
                mintUrl: 'https://mint.example.com',
                unit: 'sat',
                outputs: [],
                createdAtMs: 1700000000000,
              ),
            ],
          ),
        );
        final block = await evaluateWalletDeletionBlock(
          pubkey: pubkey,
          localStore: store,
        );
        expect(
          block,
          const WalletAccountDeletionBlock(
            reason: WalletAccountDeletionBlockReason.hasPendingRecovery,
            pendingOperations: 1,
          ),
        );
      },
    );

    test(
      'returns unreadableLocalWallet when local store throws on read',
      () async {
        final block = await evaluateWalletDeletionBlock(
          pubkey: pubkey,
          localStore: _ThrowingLocalStore(),
        );
        expect(
          block,
          const WalletAccountDeletionBlock(
            reason: WalletAccountDeletionBlockReason.unreadableLocalWallet,
          ),
        );
      },
    );
  });

  group('performWalletAccountCleanup', () {
    test('drains active and closing writers and deletes only target account '
        'from local store', () async {
      final store = InMemoryWalletLocalStore();
      await store.write(const WalletLocalState(accountPubkey: pubkey));
      await store.write(const WalletLocalState(accountPubkey: otherPubkey));

      final repo = _FakeDeletionWalletRepository(
        initialSnapshot: const WalletSnapshot(
          isEnabled: true,
          isInitialized: true,
        ),
      );
      final closingCompleter = Completer<void>();
      final activeWallets = <String, WalletRepository>{pubkey: repo};
      final closingWallets = <String, Future<void>>{
        pubkey: closingCompleter.future,
      };

      var cleanupDone = false;
      final future = performWalletAccountCleanup(
        pubkey: pubkey,
        localStore: store,
        activeWallets: activeWallets,
        closingWallets: closingWallets,
      ).then((_) => cleanupDone = true);

      await pumpEventQueue();
      expect(repo.clearCalls, 1);
      expect(repo.disposeCalls, 1);
      expect(activeWallets.containsKey(pubkey), isFalse);
      // Must wait for prior closing writer before deleting file.
      expect(cleanupDone, isFalse);

      closingCompleter.complete();
      await future;

      expect(cleanupDone, isTrue);
      expect(await store.read(pubkey), isNull);
      expect(await store.read(otherPubkey), isNotNull);
    });
  });

  group('SecureWalletLocalStore.hasLocalWallet', () {
    test('tracks file existence across write and delete', () async {
      final tempDir = await Directory.systemTemp.createTemp('wallet_has_test_');
      addTearDown(() => tempDir.delete(recursive: true));

      final backing = <String, String>{};
      final storage = _MockSecureStorage();
      when(
        () => storage.read(key: any(named: 'key')),
      ).thenAnswer((inv) async => backing[inv.namedArguments[#key] as String]);
      when(
        () => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenAnswer((inv) async {
        backing[inv.namedArguments[#key] as String] =
            inv.namedArguments[#value] as String;
      });
      when(() => storage.delete(key: any(named: 'key')))
          .thenAnswer((inv) async {
            backing.remove(inv.namedArguments[#key] as String);
          });

      final store = SecureWalletLocalStore(
        secureStorage: storage,
        directoryProvider: () async => tempDir,
      );

      expect(await store.hasLocalWallet(pubkey), isFalse);
      await store.write(const WalletLocalState(accountPubkey: pubkey));
      expect(await store.hasLocalWallet(pubkey), isTrue);
      await store.delete(pubkey);
      expect(await store.hasLocalWallet(pubkey), isFalse);
    });
  });

  group('walletPaymentFailureMessage', () {
    test('maps every WalletPaymentFailure to a localized message', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        walletPaymentFailureMessage(
          l10n,
          WalletPaymentFailure.insufficientBalance,
        ),
        l10n.walletPaymentInsufficientBalance,
      );
      expect(
        walletPaymentFailureMessage(
          l10n,
          WalletPaymentFailure.recipientUnavailable,
        ),
        l10n.zapRecipientWalletUnavailable,
      );
      expect(
        walletPaymentFailureMessage(l10n, WalletPaymentFailure.sendingDisabled),
        l10n.walletPaymentSendingDisabled,
      );
      expect(
        walletPaymentFailureMessage(l10n, WalletPaymentFailure.invalidInput),
        l10n.walletPaymentInvalidInput,
      );
      expect(walletPaymentFailureMessage(l10n, null), l10n.walletGenericError);
    });
  });
}
