// ABOUTME: Unit tests for SecureWalletLocalStore and wallet build gating.
// ABOUTME: Verifies encrypted atomic persistence and default-off compile gate.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/config/wallet_build_config.dart';
import 'package:openvine/features/wallet/storage/secure_wallet_local_store.dart';
import 'package:openvine/providers/wallet_providers.dart';
import 'package:wallet_repository/wallet_repository.dart';

class _MockFlutterSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  const pubkey =
      '4f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa';

  group('wallet build gating and providers', () {
    test('kZapWalletCompiled defaults to false and providers return disabled '
        'stub when not compiled in', () {
      expect(kZapWalletCompiled, isFalse);
      expect(kZapNutzapsEnabled, isFalse);
      expect(
        kWalletSignInPermissionKinds,
        containsAll(const <int>[
          17375,
          10019,
          7375,
          7376,
          9321,
          9734,
          5,
        ]),
      );
      expect(kNostrConnectWalletPermissions, contains('sign_event:17375'));
      expect(kNostrConnectWalletPermissions, contains('sign_event:10019'));

      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(walletEnabledProvider), isFalse);
      final repo = container.read(walletRepositoryProvider);
      expect(repo, isA<DisabledWalletRepository>());
      expect(repo.isEnabled, isFalse);
    });
  });

  group('SecureWalletLocalStore', () {
    late Directory tempDir;
    late _MockFlutterSecureStorage secureStorage;
    late Map<String, String> storageBacking;
    late SecureWalletLocalStore store;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('wallet_store_test_');
      secureStorage = _MockFlutterSecureStorage();
      storageBacking = <String, String>{};
      when(
        () => secureStorage.read(key: any(named: 'key')),
      ).thenAnswer((inv) async => storageBacking[inv.namedArguments[#key]]);
      when(
        () => secureStorage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenAnswer((inv) async {
        final key = inv.namedArguments[#key] as String;
        final value = inv.namedArguments[#value] as String?;
        if (value == null) {
          storageBacking.remove(key);
        } else {
          storageBacking[key] = value;
        }
      });
      when(
        () => secureStorage.delete(key: any(named: 'key')),
      ).thenAnswer((inv) async {
        storageBacking.remove(inv.namedArguments[#key]);
      });

      store = SecureWalletLocalStore(
        secureStorage: secureStorage,
        directoryProvider: () async => tempDir,
      );
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test(
      'encrypts state at rest, roundtrips cleanly, and wipes on delete',
      () async {
        expect(await store.read(pubkey), isNull);

        final state = WalletLocalState(
          accountPubkey: pubkey,
          walletPrivkeyHex: '1' * 64,
          mints: const <String>['https://mint.minibits.cash/Bitcoin'],
        );
        await store.write(state);

        // Verify file on disk is NOT plaintext JSON.
        final encFile = File('${tempDir.path}/wallet/$pubkey.enc');
        expect(encFile.existsSync(), isTrue);
        final rawBytes = encFile.readAsBytesSync();
        expect(String.fromCharCodes(rawBytes), isNot(contains('minibits')));
        expect(String.fromCharCodes(rawBytes), isNot(contains('11111111')));

        final loaded = await store.read(pubkey);
        expect(loaded, equals(state));

        await store.delete(pubkey);
        expect(encFile.existsSync(), isFalse);
        expect(storageBacking, isEmpty);
        expect(await store.read(pubkey), isNull);
      },
    );

    test('preserves wallet data when secure storage loses its key', () async {
      final state = WalletLocalState.empty(pubkey);
      await store.write(state);
      final keys = Map<String, String>.of(storageBacking);
      storageBacking.clear();

      await expectLater(store.read(pubkey), throwsStateError);
      await expectLater(store.write(state), throwsStateError);

      storageBacking.addAll(keys);
      expect(await store.read(pubkey), state);
    });
  });
}
