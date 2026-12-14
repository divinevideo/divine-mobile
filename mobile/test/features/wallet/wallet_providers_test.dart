// ABOUTME: Unit tests for wallet deletion guards, access modes, receive-endpoint policy,
// ABOUTME: failure messages, and store checks. All run with the wallet compiled out.

import 'dart:io';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/features/wallet/storage/secure_wallet_local_store.dart';
import 'package:openvine/features/wallet/wallet_payment_failure_message.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/wallet_providers.dart';
import 'package:wallet_repository/wallet_repository.dart';

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockWalletRepository extends Mock implements WalletRepository {}

class _Mode extends Notifier<WalletAccessMode> {
  _Mode(this._initial);
  final WalletAccessMode _initial;

  @override
  WalletAccessMode build() => _initial;

  void set(WalletAccessMode mode) => state = mode;
}

class _Session extends NostrSession {
  _Session(this._initial);
  final NostrSessionReadiness _initial;

  @override
  NostrSessionReadiness build() => _initial;
}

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

void main() {
  const pubkey =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

  group('evaluateWalletDeletionBlockReason', () {
    test('returns null when local store is empty', () async {
      final store = InMemoryWalletLocalStore();
      final reason = await evaluateWalletDeletionBlockReason(
        pubkey: pubkey,
        localStore: store,
      );
      expect(reason, isNull);
    });

    test('returns hasBalance when local proofs hold sats', () async {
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
      final reason = await evaluateWalletDeletionBlockReason(
        pubkey: pubkey,
        localStore: store,
      );
      expect(reason, WalletAccountDeletionBlockReason.hasBalance);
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
        final reason = await evaluateWalletDeletionBlockReason(
          pubkey: pubkey,
          localStore: store,
        );
        expect(reason, WalletAccountDeletionBlockReason.hasPendingExport);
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
        final reason = await evaluateWalletDeletionBlockReason(
          pubkey: pubkey,
          localStore: store,
        );
        expect(reason, WalletAccountDeletionBlockReason.hasPendingRecovery);
      },
    );

    test(
      'returns unreadableLocalWallet when local store throws on read',
      () async {
        final reason = await evaluateWalletDeletionBlockReason(
          pubkey: pubkey,
          localStore: _ThrowingLocalStore(),
        );
        expect(reason, WalletAccountDeletionBlockReason.unreadableLocalWallet);
      },
    );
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
      when(() => storage.delete(key: any(named: 'key'))).thenAnswer((
        inv,
      ) async {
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

  group('resolveWalletAccessMode', () {
    WalletAccessMode resolve({
      bool sessionReady = true,
      bool isProtectedMinor = false,
      bool? hasLocalWallet,
      bool clearedMinor = true,
      bool isEnforced = false,
      bool enforcementCleared = true,
    }) => resolveWalletAccessMode(
      sessionReady: sessionReady,
      isProtectedMinor: isProtectedMinor,
      hasLocalWallet: hasLocalWallet,
      clearedMinor: clearedMinor,
      isEnforced: isEnforced,
      enforcementCleared: enforcementCleared,
    );

    test('is full for a cleared adult whose status shows no restriction', () {
      expect(resolve(), WalletAccessMode.full);
    });

    test('is disabled until the session is ready', () {
      expect(resolve(sessionReady: false), WalletAccessMode.disabled);
    });

    test('is withdraw-only for an enforced account', () {
      expect(
        resolve(isEnforced: true, enforcementCleared: false),
        WalletAccessMode.withdrawOnly,
      );
    });

    test('is disabled while enforcement status is unknown', () {
      // Cold start, or the status call failed: never advertise or send
      // before the status confirms there is no restriction.
      expect(resolve(enforcementCleared: false), WalletAccessMode.disabled);
    });

    test('is disabled while minor clearance is unknown', () {
      expect(resolve(clearedMinor: false), WalletAccessMode.disabled);
    });

    test('is withdraw-only for a marked minor with a wallet file', () {
      expect(
        resolve(
          isProtectedMinor: true,
          hasLocalWallet: true,
          clearedMinor: false,
        ),
        WalletAccessMode.withdrawOnly,
      );
    });

    test('is disabled for a marked minor with no wallet file', () {
      expect(
        resolve(
          isProtectedMinor: true,
          hasLocalWallet: false,
          clearedMinor: false,
        ),
        WalletAccessMode.disabled,
      );
      expect(
        resolve(isProtectedMinor: true, clearedMinor: false),
        WalletAccessMode.disabled,
      );
    });
  });

  group('resolveWalletReceiveEndpointAction', () {
    WalletReceiveEndpointAction resolve({
      WalletAccessMode mode = WalletAccessMode.full,
      bool sessionReady = true,
      bool isProtectedMinor = false,
      bool? hasLocalWallet,
      bool withdrawnThisSession = false,
    }) => resolveWalletReceiveEndpointAction(
      mode: mode,
      sessionReady: sessionReady,
      isProtectedMinor: isProtectedMinor,
      hasLocalWallet: hasLocalWallet,
      withdrawnThisSession: withdrawnThisSession,
    );

    test('retracts whenever the wallet is withdraw-only', () {
      expect(
        resolve(mode: WalletAccessMode.withdrawOnly),
        WalletReceiveEndpointAction.retract,
      );
    });

    test('retracts for a marked minor with no wallet file', () {
      expect(
        resolve(
          mode: WalletAccessMode.disabled,
          isProtectedMinor: true,
          hasLocalWallet: false,
        ),
        WalletReceiveEndpointAction.retractWithoutWallet,
      );
    });

    test('waits for the wallet file check before retracting for a minor', () {
      expect(
        resolve(mode: WalletAccessMode.disabled, isProtectedMinor: true),
        WalletReceiveEndpointAction.none,
      );
    });

    test('waits for a ready session before retracting for a minor', () {
      expect(
        resolve(
          mode: WalletAccessMode.disabled,
          sessionReady: false,
          isProtectedMinor: true,
          hasLocalWallet: false,
        ),
        WalletReceiveEndpointAction.none,
      );
    });

    test('leaves an unmarked account with no wallet alone', () {
      expect(
        resolve(mode: WalletAccessMode.disabled, hasLocalWallet: false),
        WalletReceiveEndpointAction.none,
      );
    });

    test('restores once full again after a withdrawal this session', () {
      expect(
        resolve(withdrawnThisSession: true),
        WalletReceiveEndpointAction.restore,
      );
      expect(resolve(), WalletReceiveEndpointAction.none);
    });
  });

  group('applyWalletReceiveEndpointPolicy', () {
    final policy = Provider<void>(applyWalletReceiveEndpointPolicy);
    late _MockNostrClient client;
    late _MockWalletRepository repository;
    late List<WalletAccessMode> repositoryBuilds;
    late List<String> retractedWithoutWallet;
    late NotifierProvider<_Mode, WalletAccessMode> mode;

    setUp(() {
      client = _MockNostrClient();
      when(() => client.hasKeys).thenReturn(true);
      when(() => client.publicKey).thenReturn(pubkey);
      repository = _MockWalletRepository();
      when(repository.retractReceiveEndpoints).thenAnswer((_) async {});
      repositoryBuilds = [];
      retractedWithoutWallet = [];
    });

    ProviderContainer start({
      required WalletAccessMode initialMode,
      bool isProtectedMinor = false,
      bool hasLocalWallet = false,
      NostrSessionReadiness? session,
    }) {
      mode = NotifierProvider<_Mode, WalletAccessMode>(
        () => _Mode(initialMode),
      );
      final container = ProviderContainer.test(
        overrides: [
          walletAccessModeProvider.overrideWith((ref) => ref.watch(mode)),
          nostrSessionProvider.overrideWith(
            () => _Session(
              session ??
                  NostrSessionReadiness.nostrReady(
                    pubkey: pubkey,
                    client: client,
                  ),
            ),
          ),
          isProtectedMinorProvider.overrideWithValue(isProtectedMinor),
          walletHasLocalStateProvider(
            pubkey,
          ).overrideWith((ref) async => hasLocalWallet),
          walletRepositoryProvider.overrideWith((ref) {
            repositoryBuilds.add(ref.watch(walletAccessModeProvider));
            return repository;
          }),
          walletReceiveRetractorProvider.overrideWithValue(({
            required pubkey,
            required client,
          }) async {
            retractedWithoutWallet.add(pubkey);
          }),
        ],
      );
      container.listen(
        policy,
        (_, _) {},
        onError: (error, stackTrace) => fail('policy threw $error'),
      );
      return container;
    }

    test('retracts the receive endpoints of a withdraw-only wallet', () async {
      start(initialMode: WalletAccessMode.withdrawOnly);
      await pumpEventQueue();

      verify(repository.retractReceiveEndpoints).called(1);
      expect(retractedWithoutWallet, isEmpty);
    });

    test('retracts only once for the same wallet', () async {
      final container = start(initialMode: WalletAccessMode.withdrawOnly);
      await pumpEventQueue();
      container.invalidate(policy);
      container.read(policy);
      await pumpEventQueue();

      verify(repository.retractReceiveEndpoints).called(1);
    });

    test('publishes again when the account is full again', () async {
      final container = start(initialMode: WalletAccessMode.withdrawOnly);
      await pumpEventQueue();

      container.read(mode.notifier).set(WalletAccessMode.full);
      await pumpEventQueue();

      // Building the wallet in full mode re-registers the Lightning address
      // and republishes the 10019.
      expect(repositoryBuilds, [
        WalletAccessMode.withdrawOnly,
        WalletAccessMode.full,
      ]);
    });

    test('publishes again when full after an interruption', () async {
      // A session drop between the restriction and its lift leaves the
      // wallet with no listener, so only the policy starts it again.
      final container = start(initialMode: WalletAccessMode.withdrawOnly);
      await pumpEventQueue();
      container.read(mode.notifier).set(WalletAccessMode.disabled);
      await pumpEventQueue();

      container.read(mode.notifier).set(WalletAccessMode.full);
      await pumpEventQueue();

      expect(repositoryBuilds.last, WalletAccessMode.full);
    });

    test('starts no wallet for a full account it never withdrew', () async {
      start(initialMode: WalletAccessMode.full);
      await pumpEventQueue();

      expect(repositoryBuilds, isEmpty);
      expect(retractedWithoutWallet, isEmpty);
    });

    test('retracts for a marked minor with no wallet file, once', () async {
      final container = start(
        initialMode: WalletAccessMode.disabled,
        isProtectedMinor: true,
      );
      await pumpEventQueue();
      container.invalidate(policy);
      container.read(policy);
      await pumpEventQueue();

      expect(retractedWithoutWallet, [pubkey]);
      expect(repositoryBuilds, isEmpty);
    });

    test('does nothing for an unmarked account that is disabled', () async {
      start(initialMode: WalletAccessMode.disabled);
      await pumpEventQueue();

      expect(retractedWithoutWallet, isEmpty);
      expect(repositoryBuilds, isEmpty);
    });

    test('waits for a ready session before retracting for a minor', () async {
      start(
        initialMode: WalletAccessMode.disabled,
        isProtectedMinor: true,
        session: const NostrSessionReadiness.identityKnown(pubkey: pubkey),
      );
      await pumpEventQueue();

      expect(retractedWithoutWallet, isEmpty);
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
