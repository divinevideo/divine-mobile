// ABOUTME: Unit tests for wallet deletion guards, failure messages, and store checks.
// ABOUTME: Verifies every WalletAccountDeletionBlockReason blocks account deletion cleanly.

import 'dart:io';
import 'dart:ui';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/features/wallet/storage/secure_wallet_local_store.dart';
import 'package:openvine/features/wallet/wallet_payment_failure_message.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/wallet_providers.dart';
import 'package:wallet_repository/wallet_repository.dart';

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
