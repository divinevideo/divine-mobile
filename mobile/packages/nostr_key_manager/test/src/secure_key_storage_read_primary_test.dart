// ABOUTME: Tests SecureKeyStorage.readPrimaryKey and the write count behind it.
// ABOUTME: A read stays unchanged only until a PRIMARY write begins anywhere.

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show generatePrivateKey;

import '../test_setup.dart';

void main() {
  group('SecureKeyStorage.readPrimaryKey', () {
    const channel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    const primary = 'nostr_primary_key';
    late Map<String, String> native;
    late SecureKeyStorage storage;
    late SecureKeyStorage otherStorage;
    Completer<void>? primaryWriteStarted;
    Completer<void>? primaryWriteGate;
    var refusePrimaryWrite = false;

    setUp(() async {
      setupTestEnvironment();
      native = {};
      primaryWriteStarted = null;
      primaryWriteGate = null;
      refusePrimaryWrite = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            final args = call.arguments as Map<dynamic, dynamic>? ?? {};
            final key = args['key'] as String?;
            switch (call.method) {
              case 'write':
                if (key == primary) {
                  primaryWriteStarted?.complete();
                  primaryWriteStarted = null;
                  await primaryWriteGate?.future;
                  if (refusePrimaryWrite) {
                    throw PlatformException(code: 'fixture_write_refused');
                  }
                }
                native[key!] = args['value'] as String;
                return null;
              case 'read':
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
      // Two storages over the one platform store, as two account containers.
      storage = SecureKeyStorage(securityConfig: SecurityConfig.desktop);
      otherStorage = SecureKeyStorage(securityConfig: SecurityConfig.desktop);
      await storage.initialize();
      await otherStorage.initialize();
    });

    tearDown(() {
      if (primaryWriteGate case final gate? when !gate.isCompleted) {
        gate.complete();
      }
      storage.dispose();
      otherStorage.dispose();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('returns PRIMARY unchanged while nothing writes it', () async {
      final keys = await storage.generateAndStoreKeys();
      storage.clearCache();

      final read = await storage.readPrimaryKey();

      expect(read.publicKeyHex, equals(keys.publicKeyHex));
      expect(read.keyContainer?.publicKeyHex, equals(keys.publicKeyHex));
      expect(read.isUnchanged, isTrue);
    });

    test('returns no key for an empty PRIMARY', () async {
      final read = await storage.readPrimaryKey();

      expect(read.keyContainer, isNull);
      expect(read.publicKeyHex, isNull);
      expect(read.isUnchanged, isTrue);
    });

    test('changes once another storage writes PRIMARY', () async {
      await storage.generateAndStoreKeys();
      final read = await storage.readPrimaryKey();

      await otherStorage.importFromHex(generatePrivateKey());

      expect(read.isUnchanged, isFalse);
    });

    test('changes once another storage deletes PRIMARY', () async {
      await storage.generateAndStoreKeys();
      final read = await storage.readPrimaryKey();

      await otherStorage.deleteKeys();

      expect(read.isUnchanged, isFalse);
    });

    test('changes when a PRIMARY write fails', () async {
      await storage.generateAndStoreKeys();
      final read = await storage.readPrimaryKey();
      refusePrimaryWrite = true;

      await expectLater(
        otherStorage.importFromHex(generatePrivateKey()),
        throwsA(isA<SecureKeyStorageException>()),
      );

      expect(read.isUnchanged, isFalse);
    });

    test('stays unchanged when another key is written', () async {
      await storage.generateAndStoreKeys();
      final read = await storage.readPrimaryKey();
      final other = SecureKeyContainer.fromPrivateKeyHex(generatePrivateKey());
      addTearDown(other.dispose);

      await otherStorage.storeIdentityKeyContainer(other.npub, other);

      expect(read.isUnchanged, isTrue);
    });

    test('is not unchanged when a PRIMARY write runs as it begins', () async {
      await storage.generateAndStoreKeys();
      final started = primaryWriteStarted = Completer<void>();
      final gate = primaryWriteGate = Completer<void>();
      final replacement = generatePrivateKey();
      final replacementKeys = SecureKeyContainer.fromPrivateKeyHex(replacement);
      addTearDown(replacementKeys.dispose);
      final write = otherStorage.importFromHex(replacement);
      await started.future;

      final read = await storage.readPrimaryKey();
      expect(read.isUnchanged, isFalse);
      gate.complete();
      await write;

      expect(read.isUnchanged, isFalse);
      final settled = await storage.readPrimaryKey();
      expect(settled.publicKeyHex, equals(replacementKeys.publicKeyHex));
      expect(settled.isUnchanged, isTrue);
    });
  });
}
