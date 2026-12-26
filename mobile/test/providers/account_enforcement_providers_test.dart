// ABOUTME: Tests all-account Funnelcake enforcement provider behavior.
// ABOUTME: Covers signer gating, account isolation, and retained restrictions.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Event;
import 'package:openvine/models/account_enforcement_status.dart';
import 'package:openvine/models/auth_rpc_capability.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/providers/account_enforcement_providers.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/repositories/account_enforcement_repository.dart';
import 'package:openvine/services/account_status_api_client.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/nip98_auth_service.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockNip98AuthService extends Mock implements Nip98AuthService {}

class _QueueStatusClient extends AccountStatusApiClient {
  _QueueStatusClient(this.results)
    : super(
        baseUri: Uri.parse('https://api.divine.video'),
        authHeaderProvider: ({required url, required method}) async => null,
      );

  final List<Object> results;
  final List<String> requestedPubkeys = [];

  @override
  Future<FunnelcakeAccountStatusResponse> fetchStatus({
    required String expectedPubkey,
  }) async {
    requestedPubkeys.add(expectedPubkey);
    final result = results.removeAt(0);
    if (result is FunnelcakeAccountStatus) {
      return FunnelcakeAccountStatusResponse(result);
    }
    throw result;
  }
}

class _ControlledStatusClient extends AccountStatusApiClient {
  _ControlledStatusClient(this.results)
    : super(
        baseUri: Uri.parse('https://api.divine.video'),
        authHeaderProvider: ({required url, required method}) async => null,
      );

  final List<Completer<FunnelcakeAccountStatus>> results;

  @override
  Future<FunnelcakeAccountStatusResponse> fetchStatus({
    required String expectedPubkey,
  }) => results.removeAt(0).future.then(FunnelcakeAccountStatusResponse.new);
}

class _ActivePubkey extends Notifier<String?> {
  @override
  String? build() => _pubkeyA;

  void switchTo(String? pubkey) => state = pubkey;
}

const _pubkeyA =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _pubkeyB =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

ProviderContainer _container({
  required AuthService authService,
  required _QueueStatusClient client,
  AccountRestrictionMemory? memory,
}) {
  return ProviderContainer(
    overrides: [
      currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
      currentAuthRpcCapabilityProvider.overrideWithValue(
        AuthRpcCapability.rpcReady,
      ),
      authServiceProvider.overrideWithValue(authService),
      accountEnforcementRepositoryProvider.overrideWithValue(
        AccountEnforcementRepository(apiClient: client),
      ),
      if (memory != null)
        accountRestrictionMemoryProvider.overrideWithValue(memory),
    ],
  );
}

/// A read that failed, as opposed to one that was never sent because the
/// signer was not ready. The launch notice counts only the first.
final Matcher _failedRead = isA<AccountStatusUnavailable>().having(
  (error) => error is AccountStatusSignerNotReady,
  'is a signer not ready yet',
  isFalse,
);

/// A local-key account whose Funnelcake status flips from active to suspended
/// while a user-approved interactive read is in flight.
///
/// Request 1 is the passive cold read and request 2 the interactive retry;
/// both answer `active`, and request 2 is held until [_FlipHarness.release].
/// Every later request answers `suspended`.
class _FlipHarness {
  _FlipHarness() {
    final authService = _MockAuthService();
    when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
    when(() => authService.canPublishNostrWritesNow).thenReturn(true);
    final nip98 = _MockNip98AuthService();
    when(
      () => nip98.createAuthToken(
        url: any(named: 'url'),
        method: HttpMethod.get,
        allowUserInteraction: any(named: 'allowUserInteraction'),
      ),
    ).thenAnswer((_) async {
      final now = DateTime.utc(2026);
      return Nip98Token(
        token: 'approved-token',
        signedEvent: Event(_pubkeyA, 27235, const [], ''),
        createdAt: now,
        expiresAt: now.add(const Duration(minutes: 1)),
      );
    });
    container = ProviderContainer(
      overrides: [
        currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
        currentAuthRpcCapabilityProvider.overrideWithValue(
          AuthRpcCapability.rpcReady,
        ),
        authServiceProvider.overrideWithValue(authService),
        nip98AuthServiceProvider.overrideWithValue(nip98),
        currentEnvironmentProvider.overrideWithBuild(
          (_, _) => EnvironmentConfig.production,
        ),
        instrumentedHttpClientFactoryProvider.overrideWithValue(
          () => MockClient((request) async {
            requests++;
            final number = requests;
            if (number == 2) {
              interactiveStarted.complete();
              await _release.future;
            }
            return http.Response(
              jsonEncode({
                'pubkey': _pubkeyA,
                'status': number <= 2 ? 'active' : 'suspended',
              }),
              200,
            );
          }),
        ),
      ],
    );
    container.listen(accountEnforcementStatusProvider, (_, _) {});
    cleared = container.listen(isAccountEnforcementClearedProvider, (_, _) {});
  }

  late final ProviderContainer container;
  late final ProviderSubscription<bool> cleared;
  final Completer<void> interactiveStarted = Completer<void>();
  final Completer<void> _release = Completer<void>();
  int requests = 0;

  void release() => _release.complete();

  Future<AccountEnforcementStatus> read() =>
      container.read(accountEnforcementStatusProvider.future);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('accountEnforcementStatusProvider', () {
    test('only an explicit retry can prompt for request approval', () async {
      final authService = _MockAuthService();
      when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      final nip98 = _MockNip98AuthService();
      final approvals = <bool>[];
      when(
        () => nip98.createAuthToken(
          url: any(named: 'url'),
          method: HttpMethod.get,
          allowUserInteraction: any(named: 'allowUserInteraction'),
        ),
      ).thenAnswer((call) async {
        final interactive = call.namedArguments[#allowUserInteraction] as bool;
        approvals.add(interactive);
        if (!interactive) return null;
        final now = DateTime.utc(2026);
        return Nip98Token(
          token: 'test-token',
          signedEvent: Event(_pubkeyA, 27235, const [], ''),
          createdAt: now,
          expiresAt: now.add(const Duration(minutes: 1)),
        );
      });
      final container = ProviderContainer(
        overrides: [
          currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
          currentAuthRpcCapabilityProvider.overrideWithValue(
            AuthRpcCapability.rpcReady,
          ),
          authServiceProvider.overrideWithValue(authService),
          nip98AuthServiceProvider.overrideWithValue(nip98),
          currentEnvironmentProvider.overrideWithBuild(
            (_, _) => EnvironmentConfig.production,
          ),
          instrumentedHttpClientFactoryProvider.overrideWithValue(
            () => MockClient((request) async {
              expect(request.headers['authorization'], 'Nostr test-token');
              return http.Response(
                jsonEncode({'pubkey': _pubkeyA, 'status': 'active'}),
                200,
              );
            }),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(accountEnforcementStatusProvider, (_, _) {});

      await expectLater(
        container.read(accountEnforcementStatusProvider.future),
        throwsA(_failedRead),
      );
      retryAccountEnforcementStatus(container);
      final status = await container.read(
        accountEnforcementStatusProvider.future,
      );
      expect(status.kind, AccountEnforcementKind.noRestrictionReported);

      refreshAccountEnforcementAfterRestriction(container);
      await expectLater(
        container.read(accountEnforcementStatusProvider.future),
        throwsA(_failedRead),
      );
      expect(approvals, [false, true, false]);
    });

    test('resume invalidation coalesces with an in-flight interactive retry '
        'instead of discarding it for a passive read', () async {
      final authService = _MockAuthService();
      when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      final nip98 = _MockNip98AuthService();
      final approvals = <bool>[];
      final interactiveStarted = Completer<void>();
      final releaseInteractive = Completer<void>();
      when(
        () => nip98.createAuthToken(
          url: any(named: 'url'),
          method: HttpMethod.get,
          allowUserInteraction: any(named: 'allowUserInteraction'),
        ),
      ).thenAnswer((call) async {
        final interactive = call.namedArguments[#allowUserInteraction] as bool;
        approvals.add(interactive);
        if (!interactive) return null;
        if (!interactiveStarted.isCompleted) {
          interactiveStarted.complete();
          await releaseInteractive.future;
        }
        final now = DateTime.utc(2026);
        return Nip98Token(
          token: 'approved-token',
          signedEvent: Event(_pubkeyA, 27235, const [], ''),
          createdAt: now,
          expiresAt: now.add(const Duration(minutes: 1)),
        );
      });
      var httpRequests = 0;
      final container = ProviderContainer(
        overrides: [
          currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
          currentAuthRpcCapabilityProvider.overrideWithValue(
            AuthRpcCapability.rpcReady,
          ),
          authServiceProvider.overrideWithValue(authService),
          nip98AuthServiceProvider.overrideWithValue(nip98),
          currentEnvironmentProvider.overrideWithBuild(
            (_, _) => EnvironmentConfig.production,
          ),
          instrumentedHttpClientFactoryProvider.overrideWithValue(
            () => MockClient((request) async {
              httpRequests++;
              expect(request.headers['authorization'], 'Nostr approved-token');
              return http.Response(
                jsonEncode({'pubkey': _pubkeyA, 'status': 'suspended'}),
                200,
              );
            }),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(accountEnforcementStatusProvider, (_, _) {});

      // Passive cold read fails because external signer refuses silent auth.
      await expectLater(
        container.read(accountEnforcementStatusProvider.future),
        throwsA(_failedRead),
      );

      // User taps Retry, launching interactive signer approval.
      retryAccountEnforcementStatus(container);
      final firstFuture = container.read(
        accountEnforcementStatusProvider.future,
      );
      await interactiveStarted.future;

      // AppLifecycleHandler invalidates on resume while interactive approval
      // or the HTTP request is still in flight.
      container.invalidate(accountEnforcementStatusProvider);
      final resumedFuture = container.read(
        accountEnforcementStatusProvider.future,
      );
      await container.pump();

      // Completing the interactive signer resolves the resumed read and
      // records enforcement memory without spawning a passive read.
      releaseInteractive.complete();
      final status = await resumedFuture;
      await firstFuture;

      expect(status.kind, AccountEnforcementKind.suspended);
      expect(approvals, [false, true]);
      expect(httpRequests, 1);
      expect(container.read(isAccountEnforcedProvider), isTrue);
      expect(
        container.read(accountRestrictionMemoryProvider).read(_pubkeyA)?.kind,
        AccountEnforcementKind.suspended,
      );
    });

    test(
      'retains a settled interactive unrestricted status when resume '
      'invalidation fires before Riverpod flushes the deferred rebuild',
      () async {
        final authService = _MockAuthService();
        when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
        when(() => authService.canPublishNostrWritesNow).thenReturn(true);
        final nip98 = _MockNip98AuthService();
        final httpStarted = Completer<void>();
        final releaseHttp = Completer<void>();
        final approvals = <bool>[];
        when(
          () => nip98.createAuthToken(
            url: any(named: 'url'),
            method: HttpMethod.get,
            allowUserInteraction: any(named: 'allowUserInteraction'),
          ),
        ).thenAnswer((call) async {
          final interactive =
              call.namedArguments[#allowUserInteraction] as bool;
          approvals.add(interactive);
          if (!interactive) return null;
          final now = DateTime.utc(2026);
          return Nip98Token(
            token: 'approved-token',
            signedEvent: Event(_pubkeyA, 27235, const [], ''),
            createdAt: now,
            expiresAt: now.add(const Duration(minutes: 1)),
          );
        });
        var httpRequests = 0;
        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            currentAuthRpcCapabilityProvider.overrideWithValue(
              AuthRpcCapability.rpcReady,
            ),
            authServiceProvider.overrideWithValue(authService),
            nip98AuthServiceProvider.overrideWithValue(nip98),
            currentEnvironmentProvider.overrideWithBuild(
              (_, _) => EnvironmentConfig.production,
            ),
            instrumentedHttpClientFactoryProvider.overrideWithValue(
              () => MockClient((request) async {
                httpRequests++;
                expect(
                  request.headers['authorization'],
                  'Nostr approved-token',
                );
                if (!httpStarted.isCompleted) {
                  httpStarted.complete();
                }
                await releaseHttp.future;
                return http.Response(
                  jsonEncode({'pubkey': _pubkeyA, 'status': 'active'}),
                  200,
                );
              }),
            ),
          ],
        );
        addTearDown(container.dispose);
        final sub = container.listen(
          accountEnforcementStatusProvider,
          (_, _) {},
        );
        addTearDown(sub.close);
        final clearedSub = container.listen(
          isAccountEnforcementClearedProvider,
          (_, _) {},
        );
        addTearDown(clearedSub.close);

        // Passive cold read fails because external signer refuses silent auth.
        await expectLater(
          container.read(accountEnforcementStatusProvider.future),
          throwsA(_failedRead),
        );
        expect(clearedSub.read(), isFalse);

        // User taps Retry; interactive signing succeeds and HTTP is in flight.
        retryAccountEnforcementStatus(container);
        await httpStarted.future;

        // AppLifecycleHandler invalidates on resume with NO synchronous read.
        // The interactive HTTP response settles and drains microtasks BEFORE
        // Riverpod's deferred rebuild runs on the next pump.
        container.invalidate(accountEnforcementStatusProvider);
        releaseHttp.complete();
        await pumpEventQueue();

        // Flush Riverpod's deferred rebuild; it must adopt the settled
        // unrestricted response instead of falling back to the passive client.
        await container.pump();
        final resolved = await container.read(
          accountEnforcementStatusProvider.future,
        );

        expect(resolved.kind, AccountEnforcementKind.noRestrictionReported);
        expect(clearedSub.read(), isTrue);
        expect(approvals, [false, true]);
        expect(httpRequests, 1);
      },
    );

    test(
      'a fresh Account Status visit does not reuse a settled retry',
      () async {
        final harness = _FlipHarness();
        addTearDown(harness.container.dispose);
        expect((await harness.read()).isEnforced, isFalse);

        retryAccountEnforcementStatus(harness.container);
        await harness.interactiveStarted.future;
        harness.release();
        expect((await harness.read()).isEnforced, isFalse);

        // The interactive result remains available for a nearby resume, but
        // reopening Account Status explicitly requests a new server answer.
        refreshAccountEnforcementOnVisit(harness.container);
        expect((await harness.read()).isEnforced, isTrue);
        expect(harness.requests, 3);
      },
    );

    group('a restriction reported during an interactive read', () {
      test('is not overwritten when the stale read settles before the '
          'rebuild', () async {
        final harness = _FlipHarness();
        addTearDown(harness.container.dispose);
        expect((await harness.read()).isEnforced, isFalse);

        retryAccountEnforcementStatus(harness.container);
        await harness.interactiveStarted.future;

        // An upload is rejected as restricted while the read is in flight.
        refreshAccountEnforcementAfterRestriction(harness.container);
        harness.release();
        await pumpEventQueue();
        await harness.container.pump();

        expect((await harness.read()).isEnforced, isTrue);
        expect(harness.cleared.read(), isFalse);
        expect(harness.requests, 3);
      });

      test('is not overwritten when the rebuild runs before the stale read '
          'settles', () async {
        final harness = _FlipHarness();
        addTearDown(harness.container.dispose);
        expect((await harness.read()).isEnforced, isFalse);

        retryAccountEnforcementStatus(harness.container);
        await harness.interactiveStarted.future;

        refreshAccountEnforcementAfterRestriction(harness.container);
        await harness.container.pump();
        harness.release();
        await pumpEventQueue();

        expect((await harness.read()).isEnforced, isTrue);
        expect(harness.cleared.read(), isFalse);
        expect(harness.requests, 3);
      });
    });

    test('account switch does not coalesce onto a prior account in-flight '
        'interactive retry', () async {
      final authService = _MockAuthService();
      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      final active = NotifierProvider<_ActivePubkey, String?>(
        _ActivePubkey.new,
      );
      final nip98 = _MockNip98AuthService();
      final interactiveStarted = Completer<void>();
      final releaseInteractive = Completer<void>();
      final approvals = <bool>[];
      when(
        () => nip98.createAuthToken(
          url: any(named: 'url'),
          method: HttpMethod.get,
          allowUserInteraction: any(named: 'allowUserInteraction'),
        ),
      ).thenAnswer((call) async {
        final interactive = call.namedArguments[#allowUserInteraction] as bool;
        approvals.add(interactive);
        if (!interactive) return null;
        if (!interactiveStarted.isCompleted) {
          interactiveStarted.complete();
          await releaseInteractive.future;
        }
        final now = DateTime.utc(2026);
        return Nip98Token(
          token: 'approved-a',
          signedEvent: Event(_pubkeyA, 27235, const [], ''),
          createdAt: now,
          expiresAt: now.add(const Duration(minutes: 1)),
        );
      });
      final httpCompleted = Completer<void>();
      final container = ProviderContainer(
        overrides: [
          currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
          currentAuthRpcCapabilityProvider.overrideWithValue(
            AuthRpcCapability.rpcReady,
          ),
          authServiceProvider.overrideWithValue(authService),
          activeEnforcementPubkeyProvider.overrideWith(
            (ref) => ref.watch(active),
          ),
          nip98AuthServiceProvider.overrideWithValue(nip98),
          currentEnvironmentProvider.overrideWithBuild(
            (_, _) => EnvironmentConfig.production,
          ),
          instrumentedHttpClientFactoryProvider.overrideWithValue(
            () => MockClient((request) async {
              if (!httpCompleted.isCompleted) {
                httpCompleted.complete();
              }
              return http.Response(
                jsonEncode({'pubkey': _pubkeyA, 'status': 'suspended'}),
                200,
              );
            }),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(accountEnforcementStatusProvider, (_, _) {});

      await expectLater(
        container.read(accountEnforcementStatusProvider.future),
        throwsA(_failedRead),
      );

      retryAccountEnforcementStatus(container);
      await interactiveStarted.future;

      // Switching to account B must not inherit account A's interactive fetch.
      container.read(active.notifier).switchTo(_pubkeyB);
      await expectLater(
        container.read(accountEnforcementStatusProvider.future),
        throwsA(_failedRead),
      );
      expect(approvals, [false, true, false]);

      releaseInteractive.complete();
      await httpCompleted.future;
      await container.pump();
      expect(
        container.read(accountRestrictionMemoryProvider).read(_pubkeyB),
        isNull,
      );
      expect(
        container.read(accountRestrictionMemoryProvider).read(_pubkeyA),
        isNull,
      );
    });

    test(
      'backgrounding before the first rebuild clears queued interactive '
      'permission until another user retry',
      () async {
        final authService = _MockAuthService();
        when(() => authService.canPublishNostrWritesNow).thenReturn(true);
        final nip98 = _MockNip98AuthService();
        final approvals = <bool>[];
        when(
          () => nip98.createAuthToken(
            url: any(named: 'url'),
            method: HttpMethod.get,
            allowUserInteraction: any(named: 'allowUserInteraction'),
          ),
        ).thenAnswer((call) async {
          final interactive =
              call.namedArguments[#allowUserInteraction] as bool;
          approvals.add(interactive);
          if (!interactive) return null;
          final now = DateTime.utc(2026);
          return Nip98Token(
            token: 'approved-a',
            signedEvent: Event(_pubkeyA, 27235, const [], ''),
            createdAt: now,
            expiresAt: now.add(const Duration(minutes: 1)),
          );
        });
        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            currentAuthRpcCapabilityProvider.overrideWithValue(
              AuthRpcCapability.rpcReady,
            ),
            authServiceProvider.overrideWithValue(authService),
            activeEnforcementPubkeyProvider.overrideWithValue(_pubkeyA),
            nip98AuthServiceProvider.overrideWithValue(nip98),
            currentEnvironmentProvider.overrideWithBuild(
              (_, _) => EnvironmentConfig.production,
            ),
            instrumentedHttpClientFactoryProvider.overrideWithValue(
              () => MockClient(
                (_) async => http.Response(
                  jsonEncode({'pubkey': _pubkeyA, 'status': 'active'}),
                  200,
                ),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);
        container.listen(accountEnforcementStatusProvider, (_, _) {});

        // Initial passive read fails when the signer requires interaction.
        await expectLater(
          container.read(accountEnforcementStatusProvider.future),
          throwsA(_failedRead),
        );
        expect(approvals, [false]);

        // Queue an interactive retry, then background and resume before
        // Riverpod flushes the deferred rebuild.
        retryAccountEnforcementStatus(container);
        container.read(appForegroundProvider.notifier).setForeground(false);
        container.read(appForegroundProvider.notifier).setForeground(true);

        // Passive resume must not open an interactive signer prompt.
        await expectLater(
          container.read(accountEnforcementStatusProvider.future),
          throwsA(_failedRead),
        );
        expect(approvals, [false, false]);

        // A fresh explicit user retry succeeds with interactive auth.
        retryAccountEnforcementStatus(container);
        final resolved = await container.read(
          accountEnforcementStatusProvider.future,
        );
        expect(resolved.kind, AccountEnforcementKind.noRestrictionReported);
        expect(approvals, [false, false, true]);
      },
    );

    test('a developer override answers without a request', () async {
      final authService = _MockAuthService();
      when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      final client = _QueueStatusClient([FunnelcakeAccountStatus.active]);
      final container = _container(authService: authService, client: client);
      addTearDown(container.dispose);
      const simulated = AccountEnforcementStatus(
        kind: AccountEnforcementKind.banned,
        category: AccountEnforcementCategory.ageReview,
      );

      container
          .read(accountEnforcementDevOverrideProvider.notifier)
          .simulate(simulated);
      final result = await container.read(
        accountEnforcementStatusProvider.future,
      );

      expect(result, same(simulated));
      expect(client.requestedPubkeys, isEmpty);
    });

    // Settings and the account's own profile keep the status alive, so it has
    // to follow the override in both directions without a fresh first build.
    test('clearing the developer override asks Funnelcake again', () async {
      final authService = _MockAuthService();
      when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      final client = _QueueStatusClient([
        FunnelcakeAccountStatus.active,
        FunnelcakeAccountStatus.active,
      ]);
      final container = _container(authService: authService, client: client);
      addTearDown(container.dispose);
      final subscription = container.listen(
        accountEnforcementStatusProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      await container.read(accountEnforcementStatusProvider.future);
      final override = container.read(
        accountEnforcementDevOverrideProvider.notifier,
      );

      override.simulate(
        const AccountEnforcementStatus(kind: AccountEnforcementKind.banned),
      );
      final simulated = await container.read(
        accountEnforcementStatusProvider.future,
      );
      override.clear();
      final cleared = await container.read(
        accountEnforcementStatusProvider.future,
      );

      expect(simulated.kind, AccountEnforcementKind.banned);
      expect(cleared.kind, AccountEnforcementKind.noRestrictionReported);
      expect(client.requestedPubkeys, [_pubkeyA, _pubkeyA]);
    });

    // Signing out and in again keeps the container, so a simulation turned on
    // for one account must not follow the developer onto the next.
    test('a developer override ends when the account changes', () async {
      final authService = _MockAuthService();
      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      final client = _QueueStatusClient([FunnelcakeAccountStatus.active]);
      final active = NotifierProvider<_ActivePubkey, String?>(
        _ActivePubkey.new,
      );
      final container = ProviderContainer(
        overrides: [
          currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
          currentAuthRpcCapabilityProvider.overrideWithValue(
            AuthRpcCapability.rpcReady,
          ),
          authServiceProvider.overrideWithValue(authService),
          accountEnforcementRepositoryProvider.overrideWithValue(
            AccountEnforcementRepository(apiClient: client),
          ),
          activeEnforcementPubkeyProvider.overrideWith(
            (ref) => ref.watch(active),
          ),
        ],
      );
      addTearDown(container.dispose);
      container
          .read(accountEnforcementDevOverrideProvider.notifier)
          .simulate(
            const AccountEnforcementStatus(
              kind: AccountEnforcementKind.banned,
              category: AccountEnforcementCategory.ageReview,
            ),
          );
      final subscription = container.listen(
        accountEnforcementStatusProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      final simulated = await container.read(
        accountEnforcementStatusProvider.future,
      );

      container.read(active.notifier).switchTo(_pubkeyB);
      final next = await container.read(
        accountEnforcementStatusProvider.future,
      );

      expect(simulated.isAgeReviewClosure, isTrue);
      expect(next.kind, AccountEnforcementKind.noRestrictionReported);
      expect(client.requestedPubkeys, [_pubkeyB]);
    });

    test('signed out resolves without a request', () async {
      final client = _QueueStatusClient([FunnelcakeAccountStatus.active]);
      final container = ProviderContainer(
        overrides: [
          currentAuthStateProvider.overrideWithValue(AuthState.unauthenticated),
          currentAuthRpcCapabilityProvider.overrideWithValue(
            AuthRpcCapability.unavailable,
          ),
          accountEnforcementRepositoryProvider.overrideWithValue(
            AccountEnforcementRepository(apiClient: client),
          ),
        ],
      );
      addTearDown(container.dispose);

      final result = await container.read(
        accountEnforcementStatusProvider.future,
      );
      expect(result.kind, AccountEnforcementKind.signedOut);
      expect(client.requestedPubkeys, isEmpty);
    });

    test('every signer-backed authentication source uses Funnelcake', () async {
      for (final source in AuthenticationSource.values.where(
        (source) => source != AuthenticationSource.none,
      )) {
        final authService = _MockAuthService();
        when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
        when(() => authService.canPublishNostrWritesNow).thenReturn(true);
        when(() => authService.authenticationSource).thenReturn(source);
        final client = _QueueStatusClient([FunnelcakeAccountStatus.suspended]);
        final container = _container(authService: authService, client: client);

        final result = await container.read(
          accountEnforcementStatusProvider.future,
        );
        expect(
          result.kind,
          AccountEnforcementKind.suspended,
          reason: '$source',
        );
        expect(client.requestedPubkeys, [_pubkeyA], reason: '$source');
        container.dispose();
      }
    });

    test('an account with no pubkey yet is not ready to read', () async {
      final authService = _MockAuthService();
      final client = _QueueStatusClient([FunnelcakeAccountStatus.active]);
      final container = ProviderContainer(
        overrides: [
          currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
          currentAuthRpcCapabilityProvider.overrideWithValue(
            AuthRpcCapability.rpcReady,
          ),
          authServiceProvider.overrideWithValue(authService),
          accountEnforcementRepositoryProvider.overrideWithValue(
            AccountEnforcementRepository(apiClient: client),
          ),
          activeEnforcementPubkeyProvider.overrideWithValue(null),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        accountEnforcementStatusProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);

      await expectLater(
        container.read(accountEnforcementStatusProvider.future),
        throwsA(isA<AccountStatusSignerNotReady>()),
      );
      expect(client.requestedPubkeys, isEmpty);
    });

    test('pubkey-only identity is indeterminate without a request', () async {
      final authService = _MockAuthService();
      when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
      when(() => authService.canPublishNostrWritesNow).thenReturn(false);
      final client = _QueueStatusClient([FunnelcakeAccountStatus.active]);
      final container = _container(authService: authService, client: client);
      addTearDown(container.dispose);
      final subscription = container.listen(
        accountEnforcementStatusProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);

      // Not ready rather than failed, so the launch notice does not spend
      // its one retry on a read that never left the device.
      await expectLater(
        container.read(accountEnforcementStatusProvider.future),
        throwsA(isA<AccountStatusSignerNotReady>()),
      );
      expect(client.requestedPubkeys, isEmpty);
    });

    test(
      'failed refresh preserves restriction across provider disposal',
      () async {
        final authService = _MockAuthService();
        when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
        when(() => authService.canPublishNostrWritesNow).thenReturn(true);
        final memory = AccountRestrictionMemory();
        final client = _QueueStatusClient([
          FunnelcakeAccountStatus.suspended,
          const AccountStatusApiException(
            AccountStatusApiFailureKind.unavailable,
            'offline',
          ),
        ]);
        final container = _container(
          authService: authService,
          client: client,
          memory: memory,
        );
        addTearDown(container.dispose);

        final subscription = container.listen(
          accountEnforcementStatusProvider,
          (_, _) {},
        );
        await container.read(accountEnforcementStatusProvider.future);
        subscription.close();
        await container.pump();

        final failedSubscription = container.listen(
          accountEnforcementStatusProvider,
          (_, _) {},
        );
        await expectLater(
          container.read(accountEnforcementStatusProvider.future),
          throwsA(_failedRead),
        );
        failedSubscription.close();
        expect(memory.read(_pubkeyA)?.isEnforced, isTrue);
      },
    );

    test('successful active response clears retained restriction', () async {
      final authService = _MockAuthService();
      when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      final memory = AccountRestrictionMemory()
        ..record(
          _pubkeyA,
          const AccountEnforcementStatus(kind: AccountEnforcementKind.banned),
        );
      final client = _QueueStatusClient([FunnelcakeAccountStatus.active]);
      final container = _container(
        authService: authService,
        client: client,
        memory: memory,
      );
      addTearDown(container.dispose);

      await container.read(accountEnforcementStatusProvider.future);
      expect(memory.read(_pubkeyA), isNull);
    });

    test(
      'superseded refresh cannot overwrite newer restriction memory',
      () async {
        final authService = _MockAuthService();
        when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
        when(() => authService.canPublishNostrWritesNow).thenReturn(true);
        final stale = Completer<FunnelcakeAccountStatus>();
        final current = Completer<FunnelcakeAccountStatus>();
        final memory = AccountRestrictionMemory();
        final client = _ControlledStatusClient([stale, current]);
        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            currentAuthRpcCapabilityProvider.overrideWithValue(
              AuthRpcCapability.rpcReady,
            ),
            authServiceProvider.overrideWithValue(authService),
            accountEnforcementRepositoryProvider.overrideWithValue(
              AccountEnforcementRepository(apiClient: client),
            ),
            accountRestrictionMemoryProvider.overrideWithValue(memory),
          ],
        );
        addTearDown(container.dispose);

        final subscription = container.listen(
          accountEnforcementStatusProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        final staleResult = container.read(
          accountEnforcementStatusProvider.future,
        );
        await container.pump();

        container.invalidate(accountEnforcementStatusProvider);
        final currentResult = container.read(
          accountEnforcementStatusProvider.future,
        );
        current.complete(FunnelcakeAccountStatus.suspended);
        expect((await currentResult).kind, AccountEnforcementKind.suspended);
        expect(memory.read(_pubkeyA)?.kind, AccountEnforcementKind.suspended);

        stale.complete(FunnelcakeAccountStatus.active);
        await staleResult;
        expect(memory.read(_pubkeyA)?.kind, AccountEnforcementKind.suspended);
      },
    );

    test('retained restriction never leaks to another account', () {
      final memory = AccountRestrictionMemory()
        ..record(
          _pubkeyA,
          const AccountEnforcementStatus(
            kind: AccountEnforcementKind.suspended,
          ),
        );
      expect(memory.read(_pubkeyA)?.isEnforced, isTrue);
      expect(memory.read(_pubkeyB), isNull);
    });
  });

  group('ageReviewClosureLaunchShownProvider', () {
    test('marks an account shown once', () {
      final container = ProviderContainer(
        overrides: [
          activeEnforcementPubkeyProvider.overrideWithValue(_pubkeyA),
        ],
      );
      addTearDown(container.dispose);
      final shown = container.read(
        ageReviewClosureLaunchShownProvider.notifier,
      );

      expect(shown.markShown(_pubkeyA), isTrue);
      expect(shown.markShown(_pubkeyA), isFalse);
    });

    // Each developer simulation starts clean, so a closure simulated again
    // in the same session is shown on launch again.
    for (final (name, change) in [
      (
        'simulating',
        (AccountEnforcementDevOverride override) => override.simulate(
          const AccountEnforcementStatus(
            kind: AccountEnforcementKind.banned,
            category: AccountEnforcementCategory.ageReview,
          ),
        ),
      ),
      (
        'clearing',
        (AccountEnforcementDevOverride override) => override.clear(),
      ),
    ]) {
      test('forgets the mark when $name a developer override', () {
        final container = ProviderContainer(
          overrides: [
            activeEnforcementPubkeyProvider.overrideWithValue(_pubkeyA),
          ],
        );
        addTearDown(container.dispose);
        final keepActive = container.listen(
          ageReviewClosureLaunchShownProvider,
          (_, _) {},
        );
        addTearDown(keepActive.close);
        container
            .read(ageReviewClosureLaunchShownProvider.notifier)
            .markShown(_pubkeyA);

        change(container.read(accountEnforcementDevOverrideProvider.notifier));

        expect(
          container
              .read(ageReviewClosureLaunchShownProvider.notifier)
              .markShown(_pubkeyA),
          isTrue,
        );
      });
    }

    // Signing in is opening the account, so a closed account that signs out
    // and back in is told again (support-trust-safety#260). AppRootSideEffects
    // keeps the set active, which is what lets it see the sign-out at all: a
    // provider nothing listens to is paused and would miss it.
    test('forgets the mark when the account signs out', () async {
      final active = NotifierProvider<_ActivePubkey, String?>(
        _ActivePubkey.new,
      );
      final container = ProviderContainer(
        overrides: [
          activeEnforcementPubkeyProvider.overrideWith(
            (ref) => ref.watch(active),
          ),
        ],
      );
      addTearDown(container.dispose);
      final keepActive = container.listen(
        ageReviewClosureLaunchShownProvider,
        (_, _) {},
      );
      addTearDown(keepActive.close);
      container
          .read(ageReviewClosureLaunchShownProvider.notifier)
          .markShown(_pubkeyA);

      container.read(active.notifier).switchTo(null);
      // Signing out and back in are separate moments, not one synchronous
      // swap the provider could miss.
      await container.pump();
      container.read(active.notifier).switchTo(_pubkeyA);

      expect(
        container
            .read(ageReviewClosureLaunchShownProvider.notifier)
            .markShown(_pubkeyA),
        isTrue,
      );
    });
  });

  group('lastConfirmedRestrictionProvider', () {
    test('does not carry a restriction onto the next account', () async {
      final authService = _MockAuthService();
      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      final firstStatus = Completer<FunnelcakeAccountStatus>();
      final nextStatus = Completer<FunnelcakeAccountStatus>();
      final client = _ControlledStatusClient([firstStatus, nextStatus]);
      final active = NotifierProvider<_ActivePubkey, String?>(
        _ActivePubkey.new,
      );
      final container = ProviderContainer(
        overrides: [
          currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
          currentAuthRpcCapabilityProvider.overrideWithValue(
            AuthRpcCapability.rpcReady,
          ),
          authServiceProvider.overrideWithValue(authService),
          accountEnforcementRepositoryProvider.overrideWithValue(
            AccountEnforcementRepository(apiClient: client),
          ),
          activeEnforcementPubkeyProvider.overrideWith(
            (ref) => ref.watch(active),
          ),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        lastConfirmedRestrictionProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      firstStatus.complete(FunnelcakeAccountStatus.suspended);
      await container.read(accountEnforcementStatusProvider.future);
      expect(subscription.read()?.kind, AccountEnforcementKind.suspended);

      container.read(active.notifier).switchTo(_pubkeyB);
      final whileLoading = subscription.read();
      final read = container.read(accountEnforcementStatusProvider.future);
      final failure = expectLater(read, throwsA(_failedRead));
      nextStatus.completeError(
        const AccountStatusApiException(
          AccountStatusApiFailureKind.unavailable,
          'offline',
        ),
      );
      await failure;

      expect(whileLoading, isNull);
      expect(subscription.read(), isNull);
    });

    // The launch notice lets go of the status once it answers, so the next
    // reader starts a fresh read that may fail with nothing cached.
    test(
      'keeps a confirmed restriction after the status is released',
      () async {
        final authService = _MockAuthService();
        when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
        when(() => authService.canPublishNostrWritesNow).thenReturn(true);
        final client = _QueueStatusClient([
          FunnelcakeAccountStatus.suspended,
          const AccountStatusApiException(
            AccountStatusApiFailureKind.unavailable,
            'offline',
          ),
        ]);
        final container = _container(authService: authService, client: client);
        addTearDown(container.dispose);
        final launch = container.listen(
          lastConfirmedRestrictionProvider,
          (_, _) {},
        );
        await container.read(accountEnforcementStatusProvider.future);
        launch.close();
        await container.pump();

        final reopened = container.listen(
          lastConfirmedRestrictionProvider,
          (_, _) {},
        );
        addTearDown(reopened.close);
        await expectLater(
          container.read(accountEnforcementStatusProvider.future),
          throwsA(_failedRead),
        );

        expect(client.requestedPubkeys, [_pubkeyA, _pubkeyA]);
        expect(
          container.read(lastConfirmedRestrictionProvider)?.kind,
          AccountEnforcementKind.suspended,
        );
      },
    );
  });

  group('isAccountEnforcementClearedProvider', () {
    test(
      'requires a fresh unrestricted result after an account switch',
      () async {
        final authService = _MockAuthService();
        when(() => authService.canPublishNostrWritesNow).thenReturn(true);
        final firstStatus = Completer<FunnelcakeAccountStatus>();
        final nextStatus = Completer<FunnelcakeAccountStatus>();
        final client = _ControlledStatusClient([firstStatus, nextStatus]);
        final active = NotifierProvider<_ActivePubkey, String?>(
          _ActivePubkey.new,
        );
        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            currentAuthRpcCapabilityProvider.overrideWithValue(
              AuthRpcCapability.rpcReady,
            ),
            authServiceProvider.overrideWithValue(authService),
            accountEnforcementRepositoryProvider.overrideWithValue(
              AccountEnforcementRepository(apiClient: client),
            ),
            activeEnforcementPubkeyProvider.overrideWith(
              (ref) => ref.watch(active),
            ),
          ],
        );
        addTearDown(container.dispose);
        final subscription = container.listen(
          isAccountEnforcementClearedProvider,
          (_, _) {},
        );
        addTearDown(subscription.close);
        expect(subscription.read(), isFalse);
        firstStatus.complete(FunnelcakeAccountStatus.active);
        await container.read(accountEnforcementStatusProvider.future);
        expect(subscription.read(), isTrue);

        container.read(active.notifier).switchTo(_pubkeyB);
        expect(subscription.read(), isFalse);
        nextStatus.complete(FunnelcakeAccountStatus.active);
        await container.read(accountEnforcementStatusProvider.future);
        expect(subscription.read(), isTrue);
      },
    );

    test('stays cleared while a same-account refresh is in flight', () async {
      final authService = _MockAuthService();
      when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      final first = Completer<FunnelcakeAccountStatus>();
      final refresh = Completer<FunnelcakeAccountStatus>();
      final container = ProviderContainer(
        overrides: [
          currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
          currentAuthRpcCapabilityProvider.overrideWithValue(
            AuthRpcCapability.rpcReady,
          ),
          authServiceProvider.overrideWithValue(authService),
          accountEnforcementRepositoryProvider.overrideWithValue(
            AccountEnforcementRepository(
              apiClient: _ControlledStatusClient([first, refresh]),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      final seen = <bool>[];
      final subscription = container.listen(
        isAccountEnforcementClearedProvider,
        (_, next) => seen.add(next),
      );
      addTearDown(subscription.close);
      first.complete(FunnelcakeAccountStatus.active);
      await container.read(accountEnforcementStatusProvider.future);
      seen.clear();

      // What the app does on every foreground resume.
      container.invalidate(accountEnforcementStatusProvider);
      await container.pump();
      expect(subscription.read(), isTrue);

      refresh.complete(FunnelcakeAccountStatus.active);
      await container.read(accountEnforcementStatusProvider.future);
      expect(subscription.read(), isTrue);
      expect(seen, isNot(contains(false)));
    });

    test('restriction refresh drops clearance until a fresh result', () async {
      final authService = _MockAuthService();
      when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      final first = Completer<FunnelcakeAccountStatus>();
      final replacement = Completer<FunnelcakeAccountStatus>();
      final resume = Completer<FunnelcakeAccountStatus>();
      final container = ProviderContainer(
        overrides: [
          currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
          currentAuthRpcCapabilityProvider.overrideWithValue(
            AuthRpcCapability.rpcReady,
          ),
          authServiceProvider.overrideWithValue(authService),
          accountEnforcementRepositoryProvider.overrideWithValue(
            AccountEnforcementRepository(
              apiClient: _ControlledStatusClient([first, replacement, resume]),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        isAccountEnforcementClearedProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      first.complete(FunnelcakeAccountStatus.active);
      await container.read(accountEnforcementStatusProvider.future);
      expect(subscription.read(), isTrue);

      refreshAccountEnforcementAfterRestriction(container);
      expect(subscription.read(), isFalse);
      await container.pump();
      expect(subscription.read(), isFalse);

      // Resuming while the replacement fetch is pending must not restore
      // the pre-restriction clearance.
      container.invalidate(accountEnforcementStatusProvider);
      await container.pump();
      expect(subscription.read(), isFalse);
      replacement.complete(FunnelcakeAccountStatus.active);
      await pumpEventQueue();
      expect(subscription.read(), isFalse);

      resume.complete(FunnelcakeAccountStatus.active);
      await container.read(accountEnforcementStatusProvider.future);
      expect(subscription.read(), isTrue);
    });

    test('a failed refresh drops the clearance and keeps it dropped', () async {
      final authService = _MockAuthService();
      when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      final client = _QueueStatusClient([
        FunnelcakeAccountStatus.active,
        const AccountStatusApiException(
          AccountStatusApiFailureKind.unavailable,
          'offline',
        ),
        const AccountStatusApiException(
          AccountStatusApiFailureKind.unavailable,
          'offline',
        ),
      ]);
      final container = _container(authService: authService, client: client);
      addTearDown(container.dispose);
      final subscription = container.listen(
        isAccountEnforcementClearedProvider,
        (_, _) {},
      );
      addTearDown(subscription.close);
      await container.read(accountEnforcementStatusProvider.future);
      expect(subscription.read(), isTrue);

      container.invalidate(accountEnforcementStatusProvider);
      await expectLater(
        container.read(accountEnforcementStatusProvider.future),
        throwsA(_failedRead),
      );
      expect(subscription.read(), isFalse);

      // Refreshing again from the failure must not bring back the old answer.
      container.invalidate(accountEnforcementStatusProvider);
      await container.pump();
      expect(subscription.read(), isFalse);
      await expectLater(
        container.read(accountEnforcementStatusProvider.future),
        throwsA(_failedRead),
      );
      expect(subscription.read(), isFalse);
    });
  });

  // Settings and the profile header read this flag while Account Status reads
  // the restriction itself, so the two must agree.
  group('isAccountEnforcedProvider', () {
    test('stays set when the read after a release fails', () async {
      final authService = _MockAuthService();
      when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      final client = _QueueStatusClient([
        FunnelcakeAccountStatus.suspended,
        const AccountStatusApiException(
          AccountStatusApiFailureKind.unavailable,
          'offline',
        ),
      ]);
      final container = _container(authService: authService, client: client);
      addTearDown(container.dispose);
      final launch = container.listen(
        accountEnforcementStatusProvider,
        (_, _) {},
      );
      await container.read(accountEnforcementStatusProvider.future);
      launch.close();
      await container.pump();

      final settings = container.listen(isAccountEnforcedProvider, (_, _) {});
      addTearDown(settings.close);
      await expectLater(
        container.read(accountEnforcementStatusProvider.future),
        throwsA(_failedRead),
      );

      expect(client.requestedPubkeys, [_pubkeyA, _pubkeyA]);
      expect(container.read(isAccountEnforcedProvider), isTrue);
    });

    test('clears once Funnelcake reports the account active', () async {
      final authService = _MockAuthService();
      when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyA);
      when(() => authService.canPublishNostrWritesNow).thenReturn(true);
      final client = _QueueStatusClient([FunnelcakeAccountStatus.active]);
      final container = _container(
        authService: authService,
        client: client,
        memory: AccountRestrictionMemory()
          ..record(
            _pubkeyA,
            const AccountEnforcementStatus(kind: AccountEnforcementKind.banned),
          ),
      );
      addTearDown(container.dispose);

      final settings = container.listen(isAccountEnforcedProvider, (_, _) {});
      addTearDown(settings.close);
      final whileLoading = container.read(isAccountEnforcedProvider);
      await container.read(accountEnforcementStatusProvider.future);

      expect(whileLoading, isTrue);
      expect(container.read(isAccountEnforcedProvider), isFalse);
    });
  });
}
