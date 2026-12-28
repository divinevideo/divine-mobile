// ABOUTME: Replacing the active key must never destroy its only copy.
// ABOUTME: Drives import, generation and switching against failing storage.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Nip19, generatePrivateKey;

import '../test_setup.dart';

void main() {
  group('Replacing the active key', () {
    const channel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    const primary = 'nostr_primary_key';
    late Map<String, String> native;
    late Set<String> failingReads;
    late Set<String> failingWrites;
    late Set<String> droppedWrites;
    late SecureKeyStorage storage;
    late String oldPrivateKey;
    late String oldNpub;
    late String oldSlot;

    // A second instance starts with an empty cache, as the app does after a
    // restart, so it answers from what is really stored.
    SecureKeyStorage openStorage() {
      final opened = SecureKeyStorage(securityConfig: SecurityConfig.desktop);
      addTearDown(opened.dispose);
      return opened;
    }

    Future<String?> storedActiveNpub() async =>
        (await openStorage().getKeyContainer())?.npub;

    setUp(() async {
      setupTestEnvironment();
      native = {};
      failingReads = {};
      failingWrites = {};
      droppedWrites = {};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            final args = call.arguments as Map<dynamic, dynamic>? ?? {};
            final key = args['key'] as String?;
            switch (call.method) {
              case 'write':
                final value = args['value'] as String;
                if (failingWrites.contains(key)) {
                  throw PlatformException(
                    code: 'fixture_write_failed',
                    message: 'cannot store $value',
                  );
                }
                if (key != null && !droppedWrites.contains(key)) {
                  native[key] = value;
                }
                return null;
              case 'read':
                if (failingReads.contains(key)) {
                  throw PlatformException(code: 'fixture_read_failed');
                }
                return native[key];
              case 'containsKey':
                return native.containsKey(key);
              case 'readAll':
                return Map<String, String>.of(native);
              case 'delete':
                native.remove(key);
                return null;
              case 'deleteAll':
                native.clear();
                return null;
              default:
                return null;
            }
          });
      storage = openStorage();
      oldPrivateKey = generatePrivateKey();
      oldNpub = (await storage.importFromHex(oldPrivateKey)).npub;
      oldSlot = 'saved_identity_$oldNpub';
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final refusesWithoutBackup = throwsA(
      isA<SecureKeyStorageException>().having(
        (error) => error.code,
        'code',
        'primary_backup_failed',
      ),
    );

    final replacements = <String, Future<SecureKeyContainer> Function()>{
      'importFromNsec': () => storage.importFromNsec(
        Nip19.encodePrivateKey(generatePrivateKey()),
      ),
      'importFromHex': () => storage.importFromHex(generatePrivateKey()),
      'generateAndStoreKeys': () => storage.generateAndStoreKeys(),
    };

    for (final MapEntry(key: method, value: replace) in replacements.entries) {
      group(method, () {
        test('saves the old key before replacing it', () async {
          final replacement = await replace();

          expect(await storedActiveNpub(), equals(replacement.npub));
          final saved = await openStorage().getIdentityKeyContainer(oldNpub);
          expect(saved?.npub, equals(oldNpub));
        });

        test('keeps the old key when it cannot be saved', () async {
          failingWrites.add(oldSlot);

          await expectLater(replace(), refusesWithoutBackup);

          expect(await storedActiveNpub(), equals(oldNpub));
        });

        test('keeps the old key when the save did not take', () async {
          droppedWrites.add(oldSlot);

          await expectLater(replace(), refusesWithoutBackup);

          expect(await storedActiveNpub(), equals(oldNpub));
        });

        test('replaces an already saved key while saving fails', () async {
          await storage.storeIdentityKeyContainer(
            oldNpub,
            (await storage.getKeyContainer())!,
          );
          failingWrites.add(oldSlot);

          final replacement = await replace();

          expect(await storedActiveNpub(), equals(replacement.npub));
        });

        test('replaces a key that cannot be read', () async {
          storage = openStorage();
          failingReads.add(primary);

          final replacement = await replace();

          failingReads.clear();
          expect(await storedActiveNpub(), equals(replacement.npub));
        });
      });
    }

    group('switchToIdentity', () {
      late String otherNpub;

      setUp(() async {
        final other = SecureKeyContainer.fromPrivateKeyHex(
          generatePrivateKey(),
        );
        otherNpub = other.npub;
        await storage.storeIdentityKeyContainer(otherNpub, other);
      });

      test('saves the old key before replacing it', () async {
        expect(await storage.switchToIdentity(otherNpub), isTrue);

        expect(await storedActiveNpub(), equals(otherNpub));
        final saved = await openStorage().getIdentityKeyContainer(oldNpub);
        expect(saved?.npub, equals(oldNpub));
      });

      test('keeps the old key when it cannot be saved', () async {
        failingWrites.add(oldSlot);

        expect(await storage.switchToIdentity(otherNpub), isFalse);

        expect(await storedActiveNpub(), equals(oldNpub));
      });

      test('keeps the old key when the save did not take', () async {
        droppedWrites.add(oldSlot);

        expect(await storage.switchToIdentity(otherNpub), isFalse);

        expect(await storedActiveNpub(), equals(oldNpub));
      });

      test('replaces an already saved key while saving fails', () async {
        await storage.storeIdentityKeyContainer(
          oldNpub,
          (await storage.getKeyContainer())!,
        );
        failingWrites.add(oldSlot);

        expect(await storage.switchToIdentity(otherNpub), isTrue);

        expect(await storedActiveNpub(), equals(otherNpub));
      });

      test('keeps a key that cannot be read', () async {
        storage = openStorage();
        failingReads.add(primary);

        expect(await storage.switchToIdentity(otherNpub), isFalse);

        failingReads.clear();
        expect(await storedActiveNpub(), equals(oldNpub));
      });
    });

    test('saves the key when its saved copy holds no private key', () async {
      final withoutKey = SecureKeyContainer.fromPublicKey(
        (await storage.getKeyContainer())!.publicKeyHex,
      );
      await storage.storeIdentityKeyContainer(oldNpub, withoutKey);

      await storage.importFromHex(generatePrivateKey());

      expect(native[oldSlot], contains(oldPrivateKey));
    });

    test('stores the active key again without a backup', () async {
      failingWrites.add(oldSlot);

      final sameKey = await storage.importFromHex(oldPrivateKey);

      expect(sameKey.npub, equals(oldNpub));
      expect(await storedActiveNpub(), equals(oldNpub));
    });

    test('a refusal names the cause without the key it echoes', () async {
      failingWrites.add(oldSlot);

      final error = await storage
          .importFromHex(generatePrivateKey())
          .then<Object?>((_) => null, onError: (Object error) => error);

      expect('$error', contains('fixture_write_failed'));
      expect('$error', isNot(contains(oldPrivateKey)));
    });
  });
}
