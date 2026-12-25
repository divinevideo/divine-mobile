import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/services/database_encryption_bootstrap.dart';
import 'package:openvine/services/database_recovery_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

Future<LogCaptureService> _clearedLogCapture() async {
  final logs = LogCaptureService();
  await logs.clearAllLogs();
  addTearDown(logs.clearAllLogs);
  return logs;
}

Iterable<LogEntry> _bootstrapWarnings(LogCaptureService logs) => logs
    .getRecentLogs(minLevel: LogLevel.warning)
    .where((entry) => entry.name == 'DatabaseEncryptionBootstrap');

Iterable<String> _loggedText(LogCaptureService logs) => logs
    .getRecentLogs()
    .map((entry) => '${entry.message} ${entry.error ?? ''}');

/// Per-call iOS options naming [accessibility]. The plugin puts the class into
/// its delete query, so this decides which Keychain item a delete removes.
Matcher _iosClass(String accessibility) => isA<IOSOptions>().having(
  (options) => options.toMap()['accessibility'],
  'accessibility',
  accessibility,
);

void main() {
  group('generateCipherKeyHex', () {
    test('returns 64 lower-case hex characters (a raw 32-byte key)', () {
      final key = generateCipherKeyHex();
      expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
    });

    test('returns a different key each call (CSPRNG)', () {
      expect(generateCipherKeyHex(), isNot(equals(generateCipherKeyHex())));
    });
  });

  group('DatabaseEncryptionBootstrap.resolveCipherKey', () {
    late _MockSecureStorage storage;
    late Map<String, String> store;
    // The primary slot is shared. The second instance differs only in the iOS
    // accessibility it names, and exists because `delete` is the one operation
    // that filters on the class. It gets its own backing map so a test can tell
    // which instance issued a delete.
    late _MockSecureStorage legacyStorage;
    late Map<String, String> legacyStore;

    void backBy(_MockSecureStorage mock, Map<String, String> map) {
      when(
        () => mock.read(key: any(named: 'key')),
      ).thenAnswer((inv) async => map[inv.namedArguments[#key]]);
      when(
        () => mock.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenAnswer((inv) async {
        map[inv.namedArguments[#key] as String] =
            inv.namedArguments[#value] as String;
      });
      when(
        () => mock.delete(
          key: any(named: 'key'),
          iOptions: any(named: 'iOptions'),
        ),
      ).thenAnswer((inv) async {
        map.remove(inv.namedArguments[#key] as String);
      });
    }

    setUp(() {
      storage = _MockSecureStorage();
      store = <String, String>{};
      backBy(storage, store);
      legacyStorage = _MockSecureStorage();
      legacyStore = <String, String>{};
      backBy(legacyStorage, legacyStore);
    });

    DatabaseEncryptionBootstrap buildBootstrap({
      required CipherMigrationOutcome outcome,
      required void Function() onDelete,
      Future<bool?> Function()? isProtectedDataAvailable,
      bool cipherAvailable = true,
      void Function()? onReset,
      bool Function(String rawKeyHex)? canOpenEncryptedDatabase,
      bool Function(String rawKeyHex)? salvageDatabase,
      bool Function(String rawKeyHex)? encryptedKeyMatches,
      void Function(Object error)? onRecordRecovery,
      void Function(DatabaseRecoveryOutcome outcome)? onPersistRecovery,
      bool hasPendingCorruptionRecovery = false,
      void Function()? onClearPendingCorruptionRecovery,
    }) {
      return DatabaseEncryptionBootstrap(
        secureStorage: storage,
        isProtectedDataAvailable: isProtectedDataAvailable,
        hasPendingCorruptionRecovery: () async => hasPendingCorruptionRecovery,
        clearPendingCorruptionRecovery: onClearPendingCorruptionRecovery == null
            ? null
            : () async => onClearPendingCorruptionRecovery(),
        ensureRuntime: () async {},
        isCipherAvailable: () => cipherAvailable,
        migrate: (_) async => outcome,
        deleteDatabase: () async => onDelete(),
        onDatabaseReset: onReset == null ? null : () async => onReset(),
        canOpenEncryptedDatabase: (rawKeyHex) async =>
            canOpenEncryptedDatabase?.call(rawKeyHex) ?? true,
        // Default to "nothing to salvage" so the corruption branch falls
        // through to the wipe unless a test opts in.
        salvageDatabase: (rawKeyHex) async =>
            salvageDatabase?.call(rawKeyHex) ?? false,
        // Default to "key no longer decrypts" (genuine key loss) so the wipe
        // rotates the key unless a test opts into the still-valid-key case.
        encryptedKeyMatches: (rawKeyHex) async =>
            encryptedKeyMatches?.call(rawKeyHex) ?? false,
        recordRecovery: onRecordRecovery == null
            ? null
            : (error, _) async => onRecordRecovery(error),
        persistRecoveryOutcome: onPersistRecovery == null
            ? null
            : (outcome) async => onPersistRecovery(outcome),
      );
    }

    test('rechecks an empty primary after the device unlocks', () async {
      final original = generateCipherKeyHex();
      store[dbCipherKeyStorageKey] = original;
      var locked = true;
      when(() => storage.read(key: dbCipherKeyStorageKey)).thenAnswer(
        (_) async => locked ? null : store[dbCipherKeyStorageKey],
      );
      var deleted = false;
      final bootstrap = buildBootstrap(
        outcome: CipherMigrationOutcome.alreadyEncrypted,
        isProtectedDataAvailable: () async {
          locked = false;
          return true;
        },
        onDelete: () => deleted = true,
      );
      expect(await bootstrap.resolveCipherKey(), original);
      expect(store[dbCipherKeyStorageKey], original);
      expect(deleted, isFalse);
    });

    test('an unpersisted replacement cannot trigger recovery', () async {
      when(
        () => storage.write(
          key: dbCipherKeyStorageKey,
          value: any(named: 'value'),
        ),
      ).thenAnswer((_) async {});
      var deleted = false;
      final bootstrap = buildBootstrap(
        outcome: CipherMigrationOutcome.alreadyEncrypted,
        onDelete: () => deleted = true,
      );
      await expectLater(
        bootstrap.resolveCipherKey(),
        throwsA(isA<DatabaseCipherStorageUnavailableException>()),
      );
      expect(deleted, isFalse);
    });

    test('throws StateError when SQLite3MultipleCiphers is not active', () {
      final bootstrap = buildBootstrap(
        cipherAvailable: false,
        outcome: CipherMigrationOutcome.noDatabase,
        onDelete: () {},
      );

      expect(
        bootstrap.resolveCipherKey(),
        throwsA(isA<DatabaseCipherUnavailableError>()),
      );
    });

    test(
      'surfaces an unreachable keystore as '
      'DatabaseCipherStorageUnavailableException without rotating the key',
      () async {
        // What flutter_secure_storage raises when the Keychain refuses a read
        // because the device is still locked: a status code, no prose.
        final platformFailure = PlatformException(
          code: 'Unexpected security result code',
          message: 'Code: -25308, Message: User interaction is not allowed.',
        );
        when(
          () => storage.read(key: any(named: 'key')),
        ).thenThrow(platformFailure);
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.noDatabase,
          onDelete: () {},
        );

        await expectLater(
          bootstrap.resolveCipherKey(),
          throwsA(
            isA<DatabaseCipherStorageUnavailableException>().having(
              (e) => e.cause,
              'cause',
              same(platformFailure),
            ),
          ),
        );
        verifyNever(
          () => storage.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        );
        expect(
          store,
          isEmpty,
          reason:
              'a failed read must not be read as "no key stored" — that '
              'would overwrite the only key that opens the existing database',
        );
      },
    );

    test(
      'surfaces an unwritable keystore as '
      'DatabaseCipherStorageUnavailableException',
      () async {
        // Same locked-keystore shape as the read above, on the other half of
        // the contract: a launch that has to persist a key cannot either.
        final platformFailure = PlatformException(
          code: 'Unexpected security result code',
          message: 'Code: -25308, Message: User interaction is not allowed.',
        );
        when(
          () => storage.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        ).thenThrow(platformFailure);
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.noDatabase,
          onDelete: () {},
        );

        await expectLater(
          bootstrap.resolveCipherKey(),
          throwsA(
            isA<DatabaseCipherStorageUnavailableException>().having(
              (e) => e.cause,
              'cause',
              same(platformFailure),
            ),
          ),
        );
        expect(store, isEmpty);
        expect(legacyStore, isEmpty);
      },
    );

    group('Android secure storage that can no longer decrypt the key', () {
      const storedKey =
          '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';

      setUp(() {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        store[dbCipherKeyStorageKey] = storedKey;
      });

      Future<Object?> resolveWithReadFailure(PlatformException failure) async {
        when(() => storage.read(key: any(named: 'key'))).thenThrow(failure);
        var deletedDatabase = false;
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () => deletedDatabase = true,
        );
        Object? thrown;
        try {
          await bootstrap.resolveCipherKey();
        } on Object catch (error) {
          thrown = error;
        }
        expect(
          deletedDatabase,
          isFalse,
          reason: 'the launch that finds the failure must delete nothing',
        );
        return thrown;
      }

      test(
        'reports a failed padding check as an unrecoverable key and deletes '
        'nothing',
        () async {
          final failure = _androidReadFailure(
            'javax.crypto.BadPaddingException: error:1e000065:Cipher '
            'functions:OPENSSL_internal:BAD_DECRYPT',
          );

          final thrown = await resolveWithReadFailure(failure);

          expect(
            thrown,
            isA<DatabaseCipherKeyUnrecoverableException>().having(
              (e) => e.cause,
              'cause',
              same(failure),
            ),
          );
          expect(store, {dbCipherKeyStorageKey: storedKey});
          verifyNever(
            () => storage.write(
              key: any(named: 'key'),
              value: any(named: 'value'),
            ),
          );
          verifyNever(
            () => storage.delete(
              key: any(named: 'key'),
              iOptions: any(named: 'iOptions'),
            ),
          );
        },
      );

      test('reports a failed authentication tag the same way', () async {
        final thrown = await resolveWithReadFailure(
          _androidReadFailure(
            'javax.crypto.AEADBadTagException: error:1e000065:Cipher '
            'functions:OPENSSL_internal:BAD_DECRYPT',
          ),
        );

        expect(thrown, isA<DatabaseCipherKeyUnrecoverableException>());
      });

      test('keeps a keystore failure that can heal as unavailable', () async {
        // Thrown by Android Keystore itself, e.g. while its daemon restarts.
        // Nothing proves the stored key is lost.
        final thrown = await resolveWithReadFailure(
          _androidReadFailure(
            'android.security.KeyStoreException: System error',
          ),
        );

        expect(thrown, isA<DatabaseCipherStorageUnavailableException>());
      });

      test('keeps the same failure on iOS as unavailable', () async {
        // Only Android's plugin fails this way; an iOS read error is the
        // locked-Keychain case that the next unlocked launch heals.
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

        final thrown = await resolveWithReadFailure(
          _androidReadFailure(
            'javax.crypto.BadPaddingException: error:1e000065:Cipher '
            'functions:OPENSSL_internal:BAD_DECRYPT',
          ),
        );

        expect(thrown, isA<DatabaseCipherStorageUnavailableException>());
      });
    });

    group('empty keystore while protected data is unavailable', () {
      // What a launch before the first unlock — or, for a key still stored
      // under `unlocked`, any launch while the device is locked — looks like:
      // flutter_secure_storage's iOS read drops the -25308 status and reports
      // the item as absent, so both slots read back null with no throw.
      test(
        'fails closed as DatabaseCipherStorageUnavailableException without '
        'generating a key',
        () async {
          final bootstrap = buildBootstrap(
            outcome: CipherMigrationOutcome.noDatabase,
            onDelete: () {},
            isProtectedDataAvailable: () async => false,
          );

          await expectLater(
            bootstrap.resolveCipherKey(),
            throwsA(
              isA<DatabaseCipherStorageUnavailableException>().having(
                (e) => e.cause,
                'cause',
                isA<ProtectedDataUnavailableException>(),
              ),
            ),
          );
          verifyNever(
            () => storage.write(
              key: any(named: 'key'),
              value: any(named: 'value'),
            ),
          );
          expect(
            store,
            isEmpty,
            reason:
                'an absent key is not evidence of a fresh install while the '
                'Keychain could not have shown an existing one; a generated '
                'replacement would strand the database the real key opens',
          );
        },
      );

      test('is not repairable by clearing the local database cache', () {
        // The cause deliberately names SQLITE_NOTADB, which the message
        // allowlist matches, so the type guard is the only thing returning
        // false here. With a cause whose text matches nothing — the real
        // ProtectedDataUnavailableException shape — the fall-through returns
        // false on its own and deleting the guard leaves this green.
        //
        // Repairing would delete the cipher key this error merely failed to
        // reach, turning a locked device into permanent data loss. Same trap
        // the DatabaseUnreadableError guard beside it documents.
        expect(
          shouldRepairLocalDatabaseCacheAfterBootstrapError(
            DatabaseCipherStorageUnavailableException(
              StateError('SqliteException(26): SQLITE_NOTADB'),
            ),
          ),
          isFalse,
        );
      });

      test(
        'never fails a launch that read a key, however the probe answers',
        () async {
          const existing =
              '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';
          store[dbCipherKeyStorageKey] = existing;
          final bootstrap = buildBootstrap(
            outcome: CipherMigrationOutcome.alreadyEncrypted,
            onDelete: () {},
            isProtectedDataAvailable: () async => false,
          );

          // The probe gates the accessibility rewrite, never the key that was
          // read: a key stored under first_unlock is readable while locked,
          // and a locked launch after first unlock must open the database —
          // that is the point of #9343.
          expect(await bootstrap.resolveCipherKey(), equals(existing));
        },
      );

      group('default probe', () {
        tearDown(() => debugDefaultTargetPlatformOverride = null);

        test('asks the storage on iOS', () async {
          debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
          when(
            () => storage.isCupertinoProtectedDataAvailable(),
          ).thenAnswer((_) async => false);
          final bootstrap = buildBootstrap(
            outcome: CipherMigrationOutcome.noDatabase,
            onDelete: () {},
          );

          await expectLater(
            bootstrap.resolveCipherKey(),
            throwsA(isA<DatabaseCipherStorageUnavailableException>()),
          );
          expect(store, isEmpty);
        });

        test('leaves macOS trusting an empty read, as before', () async {
          // macOS answers the probe too (12+), but a wrong `false` there
          // would fail every fresh install closed for good.
          debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
          when(() => storage.mOptions).thenReturn(
            const MacOsOptions(useDataProtectionKeyChain: false),
          );
          when(
            () => storage.isCupertinoProtectedDataAvailable(),
          ).thenAnswer((_) async => false);
          final bootstrap = buildBootstrap(
            outcome: CipherMigrationOutcome.noDatabase,
            onDelete: () {},
          );

          final key = await bootstrap.resolveCipherKey();

          expect(store[dbCipherKeyStorageKey], equals(key));
          verifyNever(() => storage.isCupertinoProtectedDataAvailable());
        });
      });

      test(
        'generates a key when the platform has no protected-data notion',
        () async {
          // Android and web report null: their backends never refuse a read
          // for lock state, so an empty keystore is a fresh install.
          final bootstrap = buildBootstrap(
            outcome: CipherMigrationOutcome.noDatabase,
            onDelete: () {},
            isProtectedDataAvailable: () async => null,
          );

          final key = await bootstrap.resolveCipherKey();

          expect(store[dbCipherKeyStorageKey], equals(key));
        },
      );
    });

    group('cipher-key slot', () {
      test('is the name every shipped build reads and writes', () {
        // A wire format, not an implementation detail. Moving the key to a
        // second slot leaves an older build — an App Store or TestFlight
        // rollback, a downgraded macOS build, a sideloaded older APK, a
        // Shorebird patch rolled back to its release baseline — reading an
        // empty slot, generating a replacement and wiping the database it
        // could still have opened. See #9385.
        expect(dbCipherKeyStorageKey, equals('db.cipher.key.v1'));
      });

      test('adopts from the name internal builds moved the key to', () {
        // Internal builds wrote the key here and deleted the primary behind
        // it. Renamed, the adoption finds nothing on those installs and the
        // bootstrap wipes a database the key could still open. See #9385.
        expect(dbCipherKeyV2StorageKey, equals('db.cipher.key.v2'));
      });
    });

    group('Keychain accessibility upgrade (#9343 class, in place)', () {
      const existing =
          '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';

      test('rewrites an existing key into its own slot so the stored item '
          'picks up the current accessibility', () async {
        store[dbCipherKeyStorageKey] = existing;
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () {},
          isProtectedDataAvailable: () async => true,
        );

        expect(await bootstrap.resolveCipherKey(), equals(existing));
        // Same slot, same value: the plugin's iOS write is what changes the
        // class, and it only does so for the item already at this key.
        verify(
          () => storage.write(key: dbCipherKeyStorageKey, value: existing),
        ).called(1);
        expect(store[dbCipherKeyStorageKey], equals(existing));
        // Only the temporary recovery copy is removed; rollback reads primary.
        expect(store, {dbCipherKeyStorageKey: existing});
        verifyNever(() => storage.delete(key: dbCipherKeyStorageKey));
        verifyNever(() => legacyStorage.read(key: any(named: 'key')));
        verifyNever(() => legacyStorage.delete(key: any(named: 'key')));
      });

      test(
        'restores the primary after a delete-then-add rewrite failure',
        () async {
          store[dbCipherKeyStorageKey] = existing;
          var writes = 0;
          var resets = 0;
          when(() => storage.write(key: dbCipherKeyStorageKey, value: existing))
              .thenAnswer((_) async {
                if (++writes == 1) {
                  store.remove(dbCipherKeyStorageKey);
                  throw PlatformException(code: 'SecItemAdd failed');
                }
                store[dbCipherKeyStorageKey] = existing;
              });
          DatabaseEncryptionBootstrap launch() => buildBootstrap(
            outcome: CipherMigrationOutcome.alreadyEncrypted,
            onDelete: () => resets++,
            isProtectedDataAvailable: () async => true,
            canOpenEncryptedDatabase: (_) => true,
          );

          expect(await launch().resolveCipherKey(), existing);
          expect(
            store[dbCipherKeyStorageKey],
            existing,
            reason: 'a rollback must still find its original primary key',
          );
          expect(await launch().resolveCipherKey(), existing);
          expect(resets, 0);
        },
      );

      test(
        'failed restoration keeps a recovery copy for the next launch',
        () async {
          store[dbCipherKeyStorageKey] = existing;
          var failWrites = true;
          var resets = 0;
          when(
            () => storage.write(key: dbCipherKeyStorageKey, value: existing),
          ).thenAnswer((_) async {
            store.remove(dbCipherKeyStorageKey);
            if (failWrites) throw PlatformException(code: 'SecItemAdd failed');
            store[dbCipherKeyStorageKey] = existing;
          });
          DatabaseEncryptionBootstrap launch() => buildBootstrap(
            outcome: CipherMigrationOutcome.alreadyEncrypted,
            onDelete: () => resets++,
            isProtectedDataAvailable: () async => true,
          );

          await expectLater(
            launch().resolveCipherKey(),
            throwsA(isA<DatabaseCipherStorageUnavailableException>()),
          );
          expect(store[dbCipherKeyStorageKey], isNull);
          expect(store[dbCipherKeyAccessibilityBackupStorageKey], existing);
          failWrites = false;
          expect(await launch().resolveCipherKey(), existing);
          expect(store, {dbCipherKeyStorageKey: existing});
          expect(resets, 0);
        },
      );

      test(
        'never rewrites the primary without a verified recovery copy',
        () async {
          store[dbCipherKeyStorageKey] = existing;
          when(
            () => storage.write(
              key: dbCipherKeyAccessibilityBackupStorageKey,
              value: existing,
            ),
          ).thenAnswer((_) async {});
          final bootstrap = buildBootstrap(
            outcome: CipherMigrationOutcome.alreadyEncrypted,
            onDelete: () {},
            isProtectedDataAvailable: () async => true,
          );
          expect(await bootstrap.resolveCipherKey(), existing);
          expect(store, {dbCipherKeyStorageKey: existing});
          verifyNever(
            () => storage.write(key: dbCipherKeyStorageKey, value: existing),
          );
        },
      );

      test(
        'recovers an interrupted rewrite before generating a new key',
        () async {
          final logs = await _clearedLogCapture();
          store[dbCipherKeyAccessibilityBackupStorageKey] = existing;
          var resets = 0;
          final bootstrap = buildBootstrap(
            outcome: CipherMigrationOutcome.alreadyEncrypted,
            onDelete: () => resets++,
            isProtectedDataAvailable: () async => true,
          );
          expect(await bootstrap.resolveCipherKey(), existing);
          expect(store, {dbCipherKeyStorageKey: existing});
          expect(resets, 0);
          expect(
            _bootstrapWarnings(logs),
            hasLength(1),
            reason:
                'an interrupted rewrite is the only field evidence that '
                'the delete-then-add window was hit',
          );
          expect(_loggedText(logs), everyElement(isNot(contains(existing))));
        },
      );

      test(
        'leaves the recovery copy alone while protected data is unavailable',
        () async {
          store[dbCipherKeyAccessibilityBackupStorageKey] = existing;
          final bootstrap = buildBootstrap(
            outcome: CipherMigrationOutcome.alreadyEncrypted,
            onDelete: () => fail('must not reset the database'),
            isProtectedDataAvailable: () async => false,
          );
          await expectLater(
            bootstrap.resolveCipherKey(),
            throwsA(
              isA<DatabaseCipherStorageUnavailableException>().having(
                (e) => e.cause,
                'cause',
                isA<ProtectedDataUnavailableException>(),
              ),
            ),
          );
          // The empty primary may be a locked item, so the copy is not
          // written over it until a launch that could have read it.
          verifyNever(
            () => storage.write(
              key: any(named: 'key'),
              value: any(named: 'value'),
            ),
          );
          expect(store, {dbCipherKeyAccessibilityBackupStorageKey: existing});
        },
      );

      test('fails closed when the recovery copy cannot be read', () async {
        store[dbCipherKeyAccessibilityBackupStorageKey] = existing;
        when(() => storage.read(key: dbCipherKeyAccessibilityBackupStorageKey))
            .thenThrow(PlatformException(code: 'Keychain unavailable'));
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () => fail('must not reset the database'),
          isProtectedDataAvailable: () async => true,
        );
        await expectLater(
          bootstrap.resolveCipherKey(),
          throwsA(isA<DatabaseCipherStorageUnavailableException>()),
        );
        expect(store, {dbCipherKeyAccessibilityBackupStorageKey: existing});
      });

      test('keeps the recovery copy when primary read-back fails', () async {
        store[dbCipherKeyAccessibilityBackupStorageKey] = existing;
        when(() => storage.write(key: dbCipherKeyStorageKey, value: existing))
            .thenAnswer((_) async {});
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () => fail('must not reset the database'),
          isProtectedDataAvailable: () async => true,
        );
        await expectLater(
          bootstrap.resolveCipherKey(),
          throwsA(isA<DatabaseCipherStorageUnavailableException>()),
        );
        expect(store, {dbCipherKeyAccessibilityBackupStorageKey: existing});
      });

      test(
        'a recovery copy that cannot be removed does not fail a launch whose '
        'primary is verified',
        () async {
          final logs = await _clearedLogCapture();
          store[dbCipherKeyStorageKey] = existing;
          when(
            () => storage.delete(key: dbCipherKeyAccessibilityBackupStorageKey),
          ).thenThrow(PlatformException(code: 'Keychain unavailable'));
          DatabaseEncryptionBootstrap launch() => buildBootstrap(
            outcome: CipherMigrationOutcome.alreadyEncrypted,
            onDelete: () => fail('must not reset the database'),
            isProtectedDataAvailable: () async => true,
          );

          expect(await launch().resolveCipherKey(), existing);
          expect(await launch().resolveCipherKey(), existing);
          expect(store, {
            dbCipherKeyStorageKey: existing,
            dbCipherKeyAccessibilityBackupStorageKey: existing,
          });
          expect(_bootstrapWarnings(logs), hasLength(2));
          expect(_loggedText(logs), everyElement(isNot(contains(existing))));
        },
      );

      test('prefers the primary to an obsolete recovery copy', () async {
        store[dbCipherKeyStorageKey] = existing;
        store[dbCipherKeyAccessibilityBackupStorageKey] = 'ab' * 32;
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () => fail('must not reset the database'),
          isProtectedDataAvailable: () async => true,
        );
        expect(await bootstrap.resolveCipherKey(), existing);
        expect(store, {dbCipherKeyStorageKey: existing});
      });

      test('does not report an existing key as generated', () async {
        store[dbCipherKeyStorageKey] = existing;
        var deleted = false;
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () => deleted = true,
          isProtectedDataAvailable: () async => true,
        );

        expect(await bootstrap.resolveCipherKey(), equals(existing));
        expect(
          deleted,
          isFalse,
          reason: 'a rewritten key is the existing key, not a generated one',
        );
      });

      test('skips the rewrite while protected data is unavailable', () async {
        store[dbCipherKeyStorageKey] = existing;
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () {},
          isProtectedDataAvailable: () async => false,
        );

        expect(await bootstrap.resolveCipherKey(), equals(existing));
        // Deleting the old item would fail with -25308 and the re-add would
        // collide with the copy that survived. The next unlocked launch does
        // it instead.
        verifyNever(
          () => storage.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        );
      });

      test('skips the rewrite where the platform has no protected-data '
          'notion', () async {
        store[dbCipherKeyStorageKey] = existing;
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () {},
          isProtectedDataAvailable: () async => null,
        );

        expect(await bootstrap.resolveCipherKey(), equals(existing));
        // Android, web and macOS never changed class, so there is nothing to
        // rewrite and no reason to touch the keystore.
        verifyNever(
          () => storage.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        );
      });

      test('a failed rewrite does not fail the launch', () async {
        final logs = await _clearedLogCapture();
        store[dbCipherKeyStorageKey] = existing;
        when(
          () => storage.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        ).thenThrow(
          PlatformException(
            code: 'Unexpected security result code',
            message: 'Code: -25308, Message: User interaction is not allowed.',
          ),
        );
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () {},
          isProtectedDataAvailable: () async => true,
        );

        expect(
          await bootstrap.resolveCipherKey(),
          equals(existing),
          reason:
              'the caller already holds a key that opens the database; a '
              'failed backup write leaves the primary intact',
        );
        expect(
          _bootstrapWarnings(logs),
          hasLength(1),
          reason:
              'a deferred rewrite leaves the locked-launch fix unapplied, '
              'and support cannot see that without a log line',
        );
        expect(_loggedText(logs), everyElement(isNot(contains(existing))));
      });

      test(
        'regenerates when the stored value is malformed without consulting '
        'the probe',
        () async {
          // A value came back, so the keystore did answer; the probe is only
          // for the case where it may have hidden an existing item.
          store[dbCipherKeyStorageKey] = 'not-a-valid-key';
          final bootstrap = buildBootstrap(
            outcome: CipherMigrationOutcome.noDatabase,
            onDelete: () {},
            isProtectedDataAvailable: () async => false,
          );

          final key = await bootstrap.resolveCipherKey();

          expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
          expect(store[dbCipherKeyStorageKey], equals(key));
        },
      );
    });

    group('key an earlier build moved to the .v2 slot', () {
      // #9380 moved the key to `.v2` on every platform and deleted the primary,
      // and internal builds shipped with it before #9385 moved the key back. On
      // those installs the primary reads back empty while the key that opens
      // the database is still in `.v2`.
      const moved =
          '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';
      final other = 'ab' * 32;

      test(
        'is adopted into the primary instead of wiping the database',
        () async {
          final logs = await _clearedLogCapture();
          store[dbCipherKeyV2StorageKey] = moved;
          final bootstrap = buildBootstrap(
            outcome: CipherMigrationOutcome.alreadyEncrypted,
            onDelete: () => fail('must not reset the database'),
            isProtectedDataAvailable: () async => true,
          );

          expect(await bootstrap.resolveCipherKey(), moved);
          expect(store, {dbCipherKeyStorageKey: moved});
          // Removed under the class #9380 wrote it with. The plugin puts the
          // class into its delete query, so a delete naming any other one would
          // leave the item behind.
          verify(
            () => storage.delete(
              key: dbCipherKeyV2StorageKey,
              iOptions: any(
                named: 'iOptions',
                that: _iosClass('first_unlock_this_device'),
              ),
            ),
          ).called(1);
          expect(
            _bootstrapWarnings(logs),
            hasLength(1),
            reason:
                'an adoption is the only field evidence of an install that '
                'ran the .v2 design',
          );
          expect(_loggedText(logs), everyElement(isNot(contains(moved))));
        },
      );

      test('stays in place when the primary cannot be written', () async {
        store[dbCipherKeyV2StorageKey] = moved;
        when(
          () => storage.write(key: dbCipherKeyStorageKey, value: moved),
        ).thenThrow(PlatformException(code: 'Keychain unavailable'));
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () => fail('must not reset the database'),
          isProtectedDataAvailable: () async => true,
        );

        await expectLater(
          bootstrap.resolveCipherKey(),
          throwsA(isA<DatabaseCipherStorageUnavailableException>()),
        );
        // The next launch finds it where it was and adopts it then.
        expect(store, {dbCipherKeyV2StorageKey: moved});
      });

      test('does not fail the launch when it cannot be removed', () async {
        store[dbCipherKeyV2StorageKey] = moved;
        when(
          () => storage.delete(
            key: dbCipherKeyV2StorageKey,
            iOptions: any(named: 'iOptions'),
          ),
        ).thenThrow(PlatformException(code: 'Keychain unavailable'));
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () => fail('must not reset the database'),
          isProtectedDataAvailable: () async => true,
        );

        // Both slots now hold the same key, and the primary wins every read.
        expect(await bootstrap.resolveCipherKey(), moved);
        expect(store, {
          dbCipherKeyStorageKey: moved,
          dbCipherKeyV2StorageKey: moved,
        });
      });

      test('loses to the primary', () async {
        store[dbCipherKeyStorageKey] = moved;
        store[dbCipherKeyV2StorageKey] = other;
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () => fail('must not reset the database'),
          isProtectedDataAvailable: () async => true,
        );

        expect(await bootstrap.resolveCipherKey(), moved);
        expect(store[dbCipherKeyStorageKey], moved);
      });

      test('loses to the recovery copy of an interrupted rewrite', () async {
        // The copy is this build's own record of the primary it was rewriting,
        // so it is newer than anything an earlier build left in `.v2`.
        store[dbCipherKeyAccessibilityBackupStorageKey] = moved;
        store[dbCipherKeyV2StorageKey] = other;
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () => fail('must not reset the database'),
          isProtectedDataAvailable: () async => true,
        );

        expect(await bootstrap.resolveCipherKey(), moved);
        expect(store[dbCipherKeyStorageKey], moved);
      });

      test(
        'is not adopted while the keychain may be withholding the primary',
        () async {
          // A tester who ran #9380 and then an older build keeps a stale `.v2`
          // beside a newer primary under `unlocked`, which the plugin reads
          // back as null while the phone is locked.
          store[dbCipherKeyStorageKey] = other;
          store[dbCipherKeyV2StorageKey] = moved;
          var locked = true;
          when(() => storage.read(key: dbCipherKeyStorageKey)).thenAnswer(
            (_) async => locked ? null : store[dbCipherKeyStorageKey],
          );
          DatabaseEncryptionBootstrap launch() => buildBootstrap(
            outcome: CipherMigrationOutcome.alreadyEncrypted,
            onDelete: () => fail('must not reset the database'),
            isProtectedDataAvailable: () async => !locked,
          );

          await expectLater(
            launch().resolveCipherKey(),
            throwsA(isA<DatabaseCipherStorageUnavailableException>()),
          );
          expect(
            store[dbCipherKeyStorageKey],
            other,
            reason: 'a locked launch must not write the stale key over it',
          );

          locked = false;
          expect(await launch().resolveCipherKey(), other);
        },
      );

      test('is removed before a replacement key is written', () async {
        // Rotation on genuine key loss. Every write of a different key clears
        // the auxiliary slots first, so none of them can bring back a key the
        // database no longer opens.
        store[dbCipherKeyStorageKey] = moved;
        store[dbCipherKeyV2StorageKey] = other;
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () {},
          isProtectedDataAvailable: () async => null,
          canOpenEncryptedDatabase: (_) => false,
        );

        final key = await bootstrap.resolveCipherKey();

        expect(key, isNot(anyOf(moved, other)));
        expect(store, {dbCipherKeyStorageKey: key});
        verifyInOrder([
          () => storage.delete(
            key: dbCipherKeyV2StorageKey,
            iOptions: any(
              named: 'iOptions',
              that: _iosClass('first_unlock_this_device'),
            ),
          ),
          () => storage.write(key: dbCipherKeyStorageKey, value: key),
        ]);
      });
    });

    test(
      'generates and persists a key on fresh install (noDatabase)',
      () async {
        var deleted = false;
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.noDatabase,
          onDelete: () => deleted = true,
        );

        final key = await bootstrap.resolveCipherKey();

        expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
        expect(store[dbCipherKeyStorageKey], equals(key));
        expect(deleted, isFalse);
      },
    );

    test('returns the key after a successful migration', () async {
      final bootstrap = buildBootstrap(
        outcome: CipherMigrationOutcome.migrated,
        onDelete: () {},
      );

      expect(await bootstrap.resolveCipherKey(), isNotNull);
    });

    test('reuses an existing key without wiping (alreadyEncrypted)', () async {
      const existing =
          '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';
      store[dbCipherKeyStorageKey] = existing;
      var deleted = false;
      final bootstrap = buildBootstrap(
        outcome: CipherMigrationOutcome.alreadyEncrypted,
        onDelete: () => deleted = true,
      );

      final key = await bootstrap.resolveCipherKey();

      expect(key, equals(existing));
      expect(deleted, isFalse, reason: 'key intact => not key-loss');
    });

    group('pending runtime-corruption recovery', () {
      const existing =
          '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';

      test(
        'salvages without consulting the probe when a previous session '
        'reported corruption',
        () async {
          store[dbCipherKeyStorageKey] = existing;
          var probed = false;
          var salvaged = false;
          final bootstrap = buildBootstrap(
            outcome: CipherMigrationOutcome.alreadyEncrypted,
            onDelete: () {},
            hasPendingCorruptionRecovery: true,
            // The probe is reactive and already missed this corruption once;
            // trusting it again would strand the user on the broken database.
            canOpenEncryptedDatabase: (_) {
              probed = true;
              return true;
            },
            salvageDatabase: (_) {
              salvaged = true;
              return true;
            },
          );

          final key = await bootstrap.resolveCipherKey();

          expect(probed, isFalse, reason: 'the flag must bypass the probe');
          expect(salvaged, isTrue);
          expect(key, equals(existing), reason: 'salvage keeps the same key');
        },
      );

      test('still trusts the probe when no corruption was reported', () async {
        store[dbCipherKeyStorageKey] = existing;
        var salvaged = false;
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () {},
          canOpenEncryptedDatabase: (_) => true,
          salvageDatabase: (_) {
            salvaged = true;
            return true;
          },
        );

        expect(await bootstrap.resolveCipherKey(), equals(existing));
        expect(salvaged, isFalse, reason: 'a healthy DB must not be salvaged');
      });

      test('clears the flag once the launch has settled it', () async {
        store[dbCipherKeyStorageKey] = existing;
        var cleared = false;
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () {},
          hasPendingCorruptionRecovery: true,
          canOpenEncryptedDatabase: (_) => true,
          salvageDatabase: (_) => true,
          onClearPendingCorruptionRecovery: () => cleared = true,
        );

        await bootstrap.resolveCipherKey();

        expect(cleared, isTrue);
      });

      test('clears the flag after a failed salvage falls through to the '
          'backup-and-recreate', () async {
        store[dbCipherKeyStorageKey] = existing;
        var cleared = false;
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () {},
          hasPendingCorruptionRecovery: true,
          canOpenEncryptedDatabase: (_) => true,
          // Salvage fails, key still decrypts => recreate under the same key.
          salvageDatabase: (_) => false,
          encryptedKeyMatches: (_) => true,
          onClearPendingCorruptionRecovery: () => cleared = true,
        );

        await bootstrap.resolveCipherKey();

        expect(
          cleared,
          isTrue,
          reason: 'a stuck flag would salvage on every launch forever',
        );
      });

      test('keeps the flag when resolution throws, so the retry still '
          'recovers', () async {
        store[dbCipherKeyStorageKey] = existing;
        var cleared = false;
        final bootstrap = buildBootstrap(
          cipherAvailable: false,
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () {},
          hasPendingCorruptionRecovery: true,
          onClearPendingCorruptionRecovery: () => cleared = true,
        );

        await expectLater(
          bootstrap.resolveCipherKey(),
          throwsA(isA<DatabaseCipherUnavailableError>()),
        );
        expect(cleared, isFalse);
      });

      test(
        'keeps the flag when the migration defers to the next launch',
        () async {
          store[dbCipherKeyStorageKey] = existing;
          var cleared = false;
          final bootstrap = buildBootstrap(
            // The migration could not complete, so it left the database exactly
            // as it was and this launch settled nothing.
            outcome: CipherMigrationOutcome.failed,
            onDelete: () {},
            hasPendingCorruptionRecovery: true,
            onClearPendingCorruptionRecovery: () => cleared = true,
          );

          expect(await bootstrap.resolveCipherKey(), isNull);
          expect(
            cleared,
            isFalse,
            reason:
                'clearing here would drop the only signal forcing the '
                'salvage once the retry classifies the file as encrypted',
          );
        },
      );

      test('keeps the flag when the database is unreadable', () async {
        store[dbCipherKeyStorageKey] = existing;
        var cleared = false;
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.unreadable,
          onDelete: () {},
          hasPendingCorruptionRecovery: true,
          onClearPendingCorruptionRecovery: () => cleared = true,
        );

        await expectLater(
          bootstrap.resolveCipherKey(),
          throwsA(isA<DatabaseUnreadableError>()),
        );
        expect(
          cleared,
          isFalse,
          reason: 'startup failed on the database, so it recovered nothing',
        );
      });
    });

    group('hot journal replayed into a file failing quick_check', () {
      const existing =
          '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';

      test(
        'keeps the database and reports it when the probe opens it',
        () async {
          store[dbCipherKeyStorageKey] = existing;
          var salvaged = false;
          Object? recorded;
          final bootstrap = buildBootstrap(
            outcome: CipherMigrationOutcome.encryptedButCorrupt,
            onDelete: () {},
            canOpenEncryptedDatabase: (_) => true,
            salvageDatabase: (_) {
              salvaged = true;
              return true;
            },
            onRecordRecovery: (error) => recorded = error,
          );

          final key = await bootstrap.resolveCipherKey();

          expect(key, equals(existing));
          expect(
            salvaged,
            isFalse,
            reason: 'salvage keeps only the local-only tables',
          );
          expect(
            recorded,
            isA<DatabaseRecoveryEvent>().having(
              (event) => event.reason,
              'reason',
              contains('quick_check'),
            ),
          );
        },
      );

      test('salvages when the probe cannot open it', () async {
        store[dbCipherKeyStorageKey] = existing;
        var salvaged = false;
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.encryptedButCorrupt,
          onDelete: () {},
          canOpenEncryptedDatabase: (_) => false,
          salvageDatabase: (_) {
            salvaged = true;
            return true;
          },
        );

        final key = await bootstrap.resolveCipherKey();

        expect(salvaged, isTrue);
        expect(key, equals(existing), reason: 'salvage keeps the same key');
      });
    });

    test('backs up the unrecoverable DB on key loss (generated key + '
        'alreadyEncrypted)', () async {
      // Empty store => key is freshly generated, but an encrypted DB already
      // exists: the keystore was reset. The DB is unrecoverable and must be
      // backed up + recreated under the new key (#570 §6).
      var deleted = false;
      final bootstrap = buildBootstrap(
        outcome: CipherMigrationOutcome.alreadyEncrypted,
        onDelete: () => deleted = true,
      );

      final key = await bootstrap.resolveCipherKey();

      expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(deleted, isTrue);
    });

    test(
      'backs up DB and rotates key when stored key no longer opens it',
      () async {
        const staleKey =
            '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';
        store[dbCipherKeyStorageKey] = staleKey;
        var deleted = false;
        var reset = false;

        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () => deleted = true,
          onReset: () => reset = true,
          canOpenEncryptedDatabase: (rawKeyHex) => rawKeyHex != staleKey,
        );

        final key = await bootstrap.resolveCipherKey();

        expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
        expect(key, isNot(equals(staleKey)));
        expect(store[dbCipherKeyStorageKey], equals(key));
        expect(deleted, isTrue);
        expect(reset, isTrue);
      },
    );

    test('persists each completed automatic recovery outcome', () async {
      const existing =
          '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';

      Future<DatabaseRecoveryOutcome> run({
        required bool keyExists,
        required bool salvageSucceeds,
        required bool keyMatches,
      }) async {
        store.clear();
        if (keyExists) store[dbCipherKeyStorageKey] = existing;
        final outcomes = <DatabaseRecoveryOutcome>[];
        await buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () {},
          canOpenEncryptedDatabase: (_) => false,
          salvageDatabase: (_) => salvageSucceeds,
          encryptedKeyMatches: (_) => keyMatches,
          onPersistRecovery: outcomes.add,
        ).resolveCipherKey();
        return outcomes.single;
      }

      expect(
        await run(
          keyExists: false,
          salvageSucceeds: false,
          keyMatches: false,
        ),
        DatabaseRecoveryOutcome.recreatedMissingKey,
      );
      expect(
        await run(
          keyExists: true,
          salvageSucceeds: true,
          keyMatches: true,
        ),
        DatabaseRecoveryOutcome.salvaged,
      );
      expect(
        await run(
          keyExists: true,
          salvageSucceeds: false,
          keyMatches: true,
        ),
        DatabaseRecoveryOutcome.recreatedCorrupt,
      );
      expect(
        await run(
          keyExists: true,
          salvageSucceeds: false,
          keyMatches: false,
        ),
        DatabaseRecoveryOutcome.recreatedKeyLoss,
      );
    });

    test(
      'a failed recovery breadcrumb never fails successful salvage',
      () async {
        const existing =
            '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';
        store[dbCipherKeyStorageKey] = existing;
        final bootstrap = DatabaseEncryptionBootstrap(
          secureStorage: storage,
          ensureRuntime: () async {},
          isCipherAvailable: () => true,
          migrate: (_) async => CipherMigrationOutcome.alreadyEncrypted,
          canOpenEncryptedDatabase: (_) async => false,
          salvageDatabase: (_) async => true,
          persistRecoveryOutcome: (_) async => throw StateError('disk full'),
        );

        expect(await bootstrap.resolveCipherKey(), existing);
      },
    );

    test(
      'salvages local data and keeps the key when a corrupt DB is repaired',
      () async {
        // The key still decrypts the DB (so it is NOT key loss) but the DB
        // failed the integrity check. Salvage rebuilds it in place under the
        // same key, so the key is kept — no rotation, no wipe — and the DM
        // sync state is cleared so DMs re-drain into the fresh DB.
        const existing =
            '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';
        store[dbCipherKeyStorageKey] = existing;
        var deleted = false;
        var reset = false;

        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () => deleted = true,
          onReset: () => reset = true,
          canOpenEncryptedDatabase: (_) => false,
          salvageDatabase: (_) => true,
        );

        final key = await bootstrap.resolveCipherKey();

        expect(key, equals(existing), reason: 'key kept, not rotated');
        expect(store[dbCipherKeyStorageKey], equals(existing));
        expect(deleted, isFalse, reason: 'no key-rotation wipe on salvage');
        expect(reset, isTrue, reason: 'DMs re-drain into the salvaged DB');
      },
    );

    test(
      'records a recovery event to Crashlytics on salvage (#116)',
      () async {
        // Recovery succeeds silently, so it never reaches the startup error
        // reporter; the bootstrap must record it as a non-fatal so the
        // corruption rate is observable.
        const existing =
            '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';
        store[dbCipherKeyStorageKey] = existing;
        Object? recorded;

        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () {},
          canOpenEncryptedDatabase: (_) => false,
          salvageDatabase: (_) => true,
          onRecordRecovery: (error) => recorded = error,
        );

        await bootstrap.resolveCipherKey();

        expect(recorded, isA<DatabaseRecoveryEvent>());
      },
    );

    test(
      'wipes and rotates the key when the key can no longer decrypt the DB',
      () async {
        // Salvage returns false AND the key no longer decrypts the file
        // (genuine key loss), so recovery must rotate the key + wipe.
        const staleKey =
            '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';
        store[dbCipherKeyStorageKey] = staleKey;
        var deleted = false;

        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () => deleted = true,
          canOpenEncryptedDatabase: (_) => false,
          salvageDatabase: (_) => false,
          encryptedKeyMatches: (_) => false,
        );

        final key = await bootstrap.resolveCipherKey();

        expect(key, isNot(equals(staleKey)));
        expect(deleted, isTrue);
      },
    );

    test(
      'wipes but keeps the key when salvage fails yet the key still decrypts',
      () async {
        // The key decrypts the schema (so it is NOT key loss) but the DB is
        // corrupt and could not be salvaged. Rotating would make the backup —
        // encrypted with this key — unreadable, so the key must be kept and the
        // DB recreated under it.
        const validKey =
            '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';
        store[dbCipherKeyStorageKey] = validKey;
        var deleted = false;

        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () => deleted = true,
          canOpenEncryptedDatabase: (_) => false,
          salvageDatabase: (_) => false,
          encryptedKeyMatches: (_) => true,
        );

        final key = await bootstrap.resolveCipherKey();

        expect(key, equals(validKey), reason: 'key kept so the backup is read');
        expect(store[dbCipherKeyStorageKey], equals(validKey));
        expect(deleted, isTrue, reason: 'the corrupt DB is still backed up');
      },
    );

    test(
      'clears DM sync state on key loss so the inbox re-drains (#5304)',
      () async {
        // Key-loss recreate wipes the Drift DB but leaves SharedPreferences; the
        // bootstrap must signal a reset so the DM sync cursors / drain-complete
        // flag are cleared, otherwise recovered chats stay stranded under
        // "Message requests".
        var reset = false;
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () {},
          onReset: () => reset = true,
        );

        await bootstrap.resolveCipherKey();

        expect(reset, isTrue);
      },
    );

    test(
      'a failing onDatabaseReset does not abort cipher-key resolution (#5304)',
      () async {
        // A SharedPreferences IO failure while clearing DM sync state must not
        // escalate into a hard cipher-key-resolution failure now that the DB
        // has already been recreated — it only re-strands requests, which the
        // drain-version bump heals.
        final bootstrap = buildBootstrap(
          outcome: CipherMigrationOutcome.alreadyEncrypted,
          onDelete: () {},
          onReset: () => throw StateError('prefs IO failure'),
        );

        final key = await bootstrap.resolveCipherKey();

        expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
      },
    );

    test(
      'Android restore without a database reopens DM history sync',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        SharedPreferences.setMockInitialValues({'unrelated': true});
        addTearDown(() => SharedPreferences.setMockInitialValues({}));
        final prefs = await SharedPreferences.getInstance();
        final sync = DmSyncState(prefs);
        final account = 'a' * 64;
        await sync.upgradeDrainVersionIfNeeded(account);
        await sync.setDrainCoveredOwnInbox(account);
        await sync.markHistoryDrainComplete(account);
        expect(sync.historyDrainComplete(account), isTrue);
        expect(sync.drainCoveredOwnInbox(account), isTrue);

        final bootstrap = DatabaseEncryptionBootstrap(
          secureStorage: storage,
          ensureRuntime: () async {},
          isCipherAvailable: () => true,
          migrate: (_) async => CipherMigrationOutcome.noDatabase,
          deleteDatabase: () async => fail('no file to delete'),
          onDatabaseReset: sync.clearAll,
        );
        await bootstrap.resolveCipherKey();

        expect(sync.historyDrainComplete(account), isFalse);
        expect(sync.drainCoveredOwnInbox(account), isFalse);
        expect(prefs.getBool('unrelated'), isTrue);
      },
    );

    for (final platform in [TargetPlatform.iOS, TargetPlatform.macOS]) {
      test(
        '${platform.name} restore without a database does not clear '
        'sync checkpoints',
        () async {
          debugDefaultTargetPlatformOverride = platform;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
          when(
            () => storage.isCupertinoProtectedDataAvailable(),
          ).thenAnswer((_) async => true);
          when(() => storage.mOptions).thenReturn(
            const MacOsOptions(useDataProtectionKeyChain: false),
          );
          var resetCalled = false;

          final bootstrap = DatabaseEncryptionBootstrap(
            secureStorage: storage,
            ensureRuntime: () async {},
            isCipherAvailable: () => true,
            migrate: (_) async => CipherMigrationOutcome.noDatabase,
            deleteDatabase: () async => fail('no file to delete'),
            onDatabaseReset: () async => resetCalled = true,
          );
          await bootstrap.resolveCipherKey();

          expect(resetCalled, isFalse);
        },
      );
    }

    test('does not clear DM sync state when the key is intact', () async {
      const existing =
          '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';
      store[dbCipherKeyStorageKey] = existing;
      var reset = false;
      final bootstrap = buildBootstrap(
        outcome: CipherMigrationOutcome.alreadyEncrypted,
        onDelete: () {},
        onReset: () => reset = true,
      );

      await bootstrap.resolveCipherKey();

      expect(reset, isFalse, reason: 'key intact => not a reset');
    });

    test('does not clear DM sync state on a normal migration', () async {
      var reset = false;
      final bootstrap = buildBootstrap(
        outcome: CipherMigrationOutcome.migrated,
        onDelete: () {},
        onReset: () => reset = true,
      );

      await bootstrap.resolveCipherKey();

      expect(reset, isFalse);
    });

    test('returns null (plaintext fallback) when migration failed', () async {
      final bootstrap = buildBootstrap(
        outcome: CipherMigrationOutcome.failed,
        onDelete: () {},
      );

      expect(await bootstrap.resolveCipherKey(), isNull);
    });

    test(
      'fails closed and preserves the key when classification is unknown',
      () async {
        const existing =
            '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';
        const error = DatabaseClassificationException(
          stage: DatabaseClassificationStage.readSchema,
          resultCode: 5,
          extendedResultCode: 5,
        );
        store[dbCipherKeyStorageKey] = existing;
        final bootstrap = DatabaseEncryptionBootstrap(
          secureStorage: storage,
          ensureRuntime: () async {},
          isCipherAvailable: () => true,
          migrate: (_) async => throw error,
          deleteDatabase: () async {},
        );

        await expectLater(bootstrap.resolveCipherKey(), throwsA(same(error)));
        expect(store[dbCipherKeyStorageKey], existing);
      },
    );

    test(
      'fails closed and preserves the key after journal recovery fails',
      () async {
        const existing =
            '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';
        const error = DatabaseHotJournalRecoveryError(
          stage: DatabaseHotJournalRecoveryStage.validateIntegrity,
        );
        store[dbCipherKeyStorageKey] = existing;
        var deleted = false;
        final bootstrap = DatabaseEncryptionBootstrap(
          secureStorage: storage,
          ensureRuntime: () async {},
          isCipherAvailable: () => true,
          migrate: (_) async => throw error,
          deleteDatabase: () async => deleted = true,
        );

        await expectLater(bootstrap.resolveCipherKey(), throwsA(same(error)));
        expect(store[dbCipherKeyStorageKey], existing);
        expect(deleted, isFalse);
        expect(
          shouldRepairLocalDatabaseCacheAfterBootstrapError(error),
          isFalse,
        );
      },
    );

    test('fails closed instead of handing back a null key for an unreadable '
        'database', () async {
      // The gap #6897 closes: this used to share the plaintext deferral's
      // enum case, so startup continued on a null key, opened the damaged file
      // anyway, and failed every statement for the rest of the session.
      var deleted = false;
      final bootstrap = buildBootstrap(
        outcome: CipherMigrationOutcome.unreadable,
        onDelete: () => deleted = true,
      );

      await expectLater(
        bootstrap.resolveCipherKey(),
        throwsA(isA<DatabaseUnreadableError>()),
      );
      expect(
        deleted,
        isFalse,
        reason:
            'the damaged file is preserved for the user-confirmed reset on '
            'the failure screen, not wiped behind their back',
      );
    });

    test('keeps the cipher key when the database is unreadable', () async {
      const existing =
          '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99';
      store[dbCipherKeyStorageKey] = existing;
      final bootstrap = buildBootstrap(
        outcome: CipherMigrationOutcome.unreadable,
        onDelete: () {},
      );

      await expectLater(
        bootstrap.resolveCipherKey(),
        throwsA(isA<DatabaseUnreadableError>()),
      );
      expect(
        store[dbCipherKeyStorageKey],
        equals(existing),
        reason:
            'nothing here proves the key is stale, and it is the only thing '
            'that can still read a backup of the damaged file',
      );
    });

    test('regenerates a key when the stored value is malformed', () async {
      store[dbCipherKeyStorageKey] = 'not-a-valid-key';
      final bootstrap = buildBootstrap(
        outcome: CipherMigrationOutcome.migrated,
        onDelete: () {},
      );

      final key = await bootstrap.resolveCipherKey();

      expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(store[dbCipherKeyStorageKey], equals(key));
    });
  });

  group('Mac App Store upgrade from the iPad app', () {
    const duplicateItem = -25299;
    final existingKey = 'ab' * 32;
    late _MockSecureStorage storage;
    late Map<String, (String, String)> items;

    String accessibility(Invocation call) =>
        (call.namedArguments[#mOptions] as MacOsOptions?)
            ?.toMap()['accessibility'] ??
        'unlocked';

    setUp(() {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      storage = _MockSecureStorage();
      items = {};
      when(() => storage.mOptions).thenReturn(MacOsOptions.defaultOptions);
      when(
        () => storage.read(
          key: any(named: 'key'),
          mOptions: any(named: 'mOptions'),
        ),
      ).thenAnswer((call) async {
        final item = items[call.namedArguments[#key]];
        return item?.$1 == accessibility(call) ? item?.$2 : null;
      });
      when(
        () => storage.containsKey(
          key: any(named: 'key'),
          mOptions: any(named: 'mOptions'),
        ),
      ).thenAnswer(
        (call) async =>
            items[call.namedArguments[#key]]?.$1 == accessibility(call),
      );
      when(
        () => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
          mOptions: any(named: 'mOptions'),
        ),
      ).thenAnswer((call) async {
        final slot = call.namedArguments[#key] as String;
        final item = items[slot];
        if (item != null && item.$1 != accessibility(call)) {
          throw PlatformException(
            code: 'Unexpected security result code',
            details: duplicateItem,
          );
        }
        items[slot] = (
          accessibility(call),
          call.namedArguments[#value] as String,
        );
      });
      when(
        () => storage.delete(
          key: any(named: 'key'),
          iOptions: any(named: 'iOptions'),
          mOptions: any(named: 'mOptions'),
        ),
      ).thenAnswer((call) async {
        final slot = call.namedArguments[#key] as String;
        if (items[slot]?.$1 == accessibility(call)) items.remove(slot);
      });
    });

    tearDown(() => debugDefaultTargetPlatformOverride = null);

    DatabaseEncryptionBootstrap bootstrap({
      bool keyDecrypts = true,
      bool hasAlternateDatabase = false,
      CipherMigrationOutcome outcome = CipherMigrationOutcome.alreadyEncrypted,
      Future<void> Function()? deleteDatabase,
    }) => DatabaseEncryptionBootstrap(
      secureStorage: storage,
      ensureRuntime: () async {},
      isCipherAvailable: () => true,
      migrate: (_) async => outcome,
      canOpenEncryptedDatabase: (key) async =>
          keyDecrypts && key == existingKey,
      salvageDatabase: (_) async => false,
      encryptedKeyMatches: (_) async => false,
      hasAlternateDatabase: () async => hasAlternateDatabase,
      deleteDatabase: deleteDatabase ?? () async => fail('Database was reset'),
    );

    test('opens the existing database with the iPad app key', () async {
      items[dbCipherKeyStorageKey] = ('first_unlock', existingKey);

      expect(await bootstrap().resolveCipherKey(), existingKey);
      expect(items, {dbCipherKeyStorageKey: ('first_unlock', existingKey)});
      verifyNever(
        () => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
          mOptions: any(named: 'mOptions'),
        ),
      );
    });

    test('fails closed when the iPad key cannot be read', () async {
      items[dbCipherKeyStorageKey] = ('first_unlock', existingKey);
      when(
        () => storage.read(
          key: any(named: 'key'),
          mOptions: any(named: 'mOptions', that: isNotNull),
        ),
      ).thenThrow(
        PlatformException(
          code: 'Unexpected security result code',
          details: -25308,
        ),
      );

      await expectLater(
        bootstrap().resolveCipherKey(),
        throwsA(isA<DatabaseCipherStorageUnavailableException>()),
      );
      expect(items, {dbCipherKeyStorageKey: ('first_unlock', existingKey)});
    });

    test('keeps using a key created by the native Mac app', () async {
      items[dbCipherKeyStorageKey] = ('unlocked', existingKey);

      expect(await bootstrap().resolveCipherKey(), existingKey);
      expect(items, {dbCipherKeyStorageKey: ('unlocked', existingKey)});
    });

    test('creates a new key in the Mac default class', () async {
      final key = await bootstrap(
        outcome: CipherMigrationOutcome.noDatabase,
      ).resolveCipherKey();

      expect(items, {dbCipherKeyStorageKey: ('unlocked', key)});
    });

    test(
      'restores a key from an interrupted iPad accessibility update',
      () async {
        items[dbCipherKeyAccessibilityBackupStorageKey] = (
          'first_unlock',
          existingKey,
        );

        expect(await bootstrap().resolveCipherKey(), existingKey);
        expect(items, {dbCipherKeyStorageKey: ('unlocked', existingKey)});
      },
    );

    test('adopts the key an earlier iPad build left in the v2 slot', () async {
      items[dbCipherKeyV2StorageKey] = (
        'first_unlock_this_device',
        existingKey,
      );

      expect(await bootstrap().resolveCipherKey(), existingKey);
      expect(items, {dbCipherKeyStorageKey: ('unlocked', existingKey)});
    });

    test(
      'rotates a key that cannot decrypt the database in its own class',
      () async {
        items[dbCipherKeyStorageKey] = ('first_unlock', existingKey);
        var reset = false;

        final replacement = await bootstrap(
          keyDecrypts: false,
          deleteDatabase: () async => reset = true,
        ).resolveCipherKey();

        expect(replacement, isNot(existingKey));
        expect(items, {dbCipherKeyStorageKey: ('first_unlock', replacement)});
        expect(reset, isTrue);
      },
    );

    test('clears iPad recovery copies before writing a new key', () async {
      items.addAll({
        dbCipherKeyStorageKey: ('first_unlock', existingKey),
        dbCipherKeyAccessibilityBackupStorageKey: ('first_unlock', existingKey),
        dbCipherKeyV2StorageKey: ('first_unlock_this_device', 'cd' * 32),
      });

      final replacement = await bootstrap(
        keyDecrypts: false,
        deleteDatabase: () async {},
      ).resolveCipherKey();

      expect(items, {dbCipherKeyStorageKey: ('first_unlock', replacement)});
    });

    test(
      'preserves a key that could still open the other Mac database',
      () async {
        items[dbCipherKeyStorageKey] = ('first_unlock', existingKey);

        await expectLater(
          bootstrap(
            keyDecrypts: false,
            hasAlternateDatabase: true,
          ).resolveCipherKey(),
          throwsA(isA<DatabaseCipherStorageUnavailableException>()),
        );
        expect(items, {dbCipherKeyStorageKey: ('first_unlock', existingKey)});
        verifyNever(
          () => storage.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
            mOptions: any(named: 'mOptions'),
          ),
        );
      },
    );

    test('removes iPad database keys during an explicit key reset', () async {
      items.addAll({
        dbCipherKeyStorageKey: ('first_unlock', existingKey),
        dbCipherKeyAccessibilityBackupStorageKey: ('first_unlock', existingKey),
        dbCipherKeyV2StorageKey: ('first_unlock_this_device', existingKey),
        'auth_key': ('first_unlock', 'keep'),
      });

      await resetEncryptedDatabaseCache(
        secureStorage: storage,
        legacySecureStorage: storage,
        hasAlternateDatabase: () async => false,
        deleteDatabase: () async {},
      );

      expect(items, {'auth_key': ('first_unlock', 'keep')});
    });
  });

  group('resetEncryptedDatabaseCache', () {
    late _MockSecureStorage storage;
    late Map<String, String> store;
    late _MockSecureStorage legacyStorage;
    late Map<String, String> legacyStore;

    setUp(() {
      storage = _MockSecureStorage();
      store = <String, String>{
        dbCipherKeyStorageKey:
            '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99',
        'auth_key': 'must-stay',
      };
      when(
        () => storage.delete(
          key: any(named: 'key'),
          iOptions: any(named: 'iOptions'),
        ),
      ).thenAnswer((inv) async {
        store.remove(inv.namedArguments[#key] as String);
      });
      legacyStorage = _MockSecureStorage();
      legacyStore = <String, String>{
        dbCipherKeyStorageKey:
            '2dd29ca851e7b56e4697b0e1f08507293d761a05ce4d1b628663f411a8086d99',
      };
      when(
        () => legacyStorage.delete(key: any(named: 'key')),
      ).thenAnswer((inv) async {
        legacyStore.remove(inv.namedArguments[#key] as String);
      });
    });

    test(
      'backs up DB, deletes only DB cipher key, and clears reset state',
      () async {
        var deleted = false;
        var reset = false;

        await resetEncryptedDatabaseCache(
          secureStorage: storage,
          legacySecureStorage: legacyStorage,
          deleteDatabase: () async => deleted = true,
          onDatabaseReset: () async => reset = true,
        );

        expect(deleted, isTrue);
        expect(store, isNot(contains(dbCipherKeyStorageKey)));
        expect(store['auth_key'], equals('must-stay'));
        expect(reset, isTrue);
      },
    );

    test(
      'retains the cipher key while backing up a coexisting database',
      () async {
        final primary = store[dbCipherKeyStorageKey];
        final legacyPrimary = legacyStore[dbCipherKeyStorageKey];
        expect(primary, isNotNull);
        expect(legacyPrimary, isNotNull);
        var backedUp = false;

        await resetEncryptedDatabaseCache(
          secureStorage: storage,
          legacySecureStorage: legacyStorage,
          hasAlternateDatabase: () async => true,
          deleteDatabase: () async => backedUp = true,
        );

        expect(backedUp, isTrue);
        expect(store[dbCipherKeyStorageKey], primary);
        expect(legacyStore[dbCipherKeyStorageKey], legacyPrimary);
        verifyNever(() => storage.delete(key: any(named: 'key')));
        verifyNever(() => legacyStorage.delete(key: any(named: 'key')));
      },
    );

    test(
      'removes the temporary recovery copy on an explicit key reset',
      () async {
        store[dbCipherKeyAccessibilityBackupStorageKey] = 'ab' * 32;
        await resetEncryptedDatabaseCache(
          secureStorage: storage,
          legacySecureStorage: legacyStorage,
          deleteDatabase: () async {},
        );
        expect(store, {'auth_key': 'must-stay'});
        expect(legacyStore, isEmpty);
      },
    );

    test(
      'removes the .v2 slot under its own class, before the primary',
      () async {
        // Left behind, it outlives the reset: the next launch finds the primary
        // empty, adopts the key from `.v2`, and the reset rotated nothing.
        store[dbCipherKeyV2StorageKey] = 'ab' * 32;

        await resetEncryptedDatabaseCache(
          secureStorage: storage,
          legacySecureStorage: legacyStorage,
          deleteDatabase: () async {},
        );

        expect(store, {'auth_key': 'must-stay'});
        verifyInOrder([
          () => storage.delete(
            key: dbCipherKeyV2StorageKey,
            iOptions: any(
              named: 'iOptions',
              that: _iosClass('first_unlock_this_device'),
            ),
          ),
          () => storage.delete(key: dbCipherKeyStorageKey),
        ]);
      },
    );

    test('failed recovery-copy cleanup leaves the primary intact', () async {
      final primary = store[dbCipherKeyStorageKey];
      expect(primary, isNotNull);
      store[dbCipherKeyAccessibilityBackupStorageKey] = primary!;
      when(() => storage.delete(key: dbCipherKeyAccessibilityBackupStorageKey))
          .thenThrow(PlatformException(code: 'Keychain unavailable'));
      await expectLater(
        resetEncryptedDatabaseCache(
          secureStorage: storage,
          legacySecureStorage: legacyStorage,
          deleteDatabase: () async {},
        ),
        throwsA(isA<PlatformException>()),
      );
      expect(store[dbCipherKeyStorageKey], primary);
      expect(store[dbCipherKeyAccessibilityBackupStorageKey], primary);
    });

    test('failed legacy cleanup leaves the primary intact', () async {
      final primary = store[dbCipherKeyStorageKey];
      expect(primary, isNotNull);
      when(() => legacyStorage.delete(key: dbCipherKeyStorageKey))
          .thenThrow(PlatformException(code: 'Keychain unavailable'));
      await expectLater(
        resetEncryptedDatabaseCache(
          secureStorage: storage,
          legacySecureStorage: legacyStorage,
          deleteDatabase: () async {},
        ),
        throwsA(isA<PlatformException>()),
      );
      expect(store[dbCipherKeyStorageKey], primary);
    });

    test(
      'deletes the pre-#9343 copy of the key through the legacy storage',
      () async {
        await resetEncryptedDatabaseCache(
          secureStorage: storage,
          legacySecureStorage: legacyStorage,
          deleteDatabase: () async {},
        );

        // The key is in one slot, but an item this device has not rewritten yet
        // still carries the pre-#9343 class, and only `delete` filters on it.
        // Without the second delete that item survives the reset, and the next
        // launch reads the key the reset was supposed to rotate.
        expect(legacyStore, isEmpty);
        verify(
          () => legacyStorage.delete(key: dbCipherKeyStorageKey),
        ).called(1);
      },
    );

    test(
      'keeps the cipher key when the caller opts out of deleting it',
      () async {
        var deleted = false;

        await resetEncryptedDatabaseCache(
          secureStorage: storage,
          legacySecureStorage: legacyStorage,
          deleteCipherKey: false,
          deleteDatabase: () async => deleted = true,
        );

        expect(deleted, isTrue);
        expect(
          store[dbCipherKeyStorageKey],
          isNotNull,
          reason:
              'the backup this leaves behind is encrypted under that key, so '
              'deleting it would make the backup permanently unreadable',
        );
        verifyNever(() => storage.delete(key: any(named: 'key')));
        verifyNever(() => legacyStorage.delete(key: any(named: 'key')));
      },
    );

    test(
      'unreadable plaintext reset deletes DB without deleting cipher key',
      () async {
        var deleted = false;
        var reset = false;

        await resetUnreadablePlaintextDatabaseCache(
          secureStorage: storage,
          legacySecureStorage: legacyStorage,
          deleteDatabase: () async => deleted = true,
          onDatabaseReset: () async => reset = true,
        );

        expect(deleted, isTrue);
        expect(reset, isTrue);
        expect(store[dbCipherKeyStorageKey], isNotNull);
        verifyNever(() => storage.delete(key: any(named: 'key')));
        verifyNever(() => legacyStorage.delete(key: any(named: 'key')));
      },
    );

    test('records completed explicit reset outcomes', () async {
      final outcomes = <DatabaseRecoveryOutcome>[];

      await resetEncryptedDatabaseCache(
        secureStorage: storage,
        legacySecureStorage: legacyStorage,
        deleteCipherKey: false,
        deleteDatabase: () async {},
        recoveryOutcome: DatabaseRecoveryOutcome.recreatedAfterBootstrapFailure,
        persistRecoveryOutcome: (outcome) async => outcomes.add(outcome),
      );
      await resetUnreadablePlaintextDatabaseCache(
        secureStorage: storage,
        legacySecureStorage: legacyStorage,
        deleteDatabase: () async {},
        persistRecoveryOutcome: (outcome) async => outcomes.add(outcome),
      );

      expect(outcomes, [
        DatabaseRecoveryOutcome.recreatedAfterBootstrapFailure,
        DatabaseRecoveryOutcome.recreatedUnreadable,
      ]);
    });
  });

  group('resolveStartupDatabaseCipherKey', () {
    test('records and rethrows bootstrap failures', () async {
      final error = StateError('secure storage unavailable');
      Object? recordedError;
      StackTrace? recordedStack;

      await expectLater(
        resolveStartupDatabaseCipherKey(
          resolveCipherKey: () async => throw error,
          recordError: (error, stack) async {
            recordedError = error;
            recordedStack = stack;
          },
        ),
        throwsA(same(error)),
      );

      expect(recordedError, same(error));
      expect(recordedStack, isNotNull);
    });

    test('rethrows bootstrap root cause when recording fails', () async {
      final bootstrapError = StateError('secure storage unavailable');

      await expectLater(
        resolveStartupDatabaseCipherKey(
          resolveCipherKey: () async => throw bootstrapError,
          recordError: (_, _) async => throw StateError('crash reporter down'),
        ),
        throwsA(same(bootstrapError)),
      );
    });

    group('undecryptable cipher key', () {
      final keyError = DatabaseCipherKeyUnrecoverableException(
        _androidReadFailure('javax.crypto.BadPaddingException: BAD_DECRYPT'),
      );

      Future<List<Object>> launch({
        required Object error,
        required Future<bool> Function() claim,
      }) async {
        final recorded = <Object>[];
        await expectLater(
          resolveStartupDatabaseCipherKey(
            resolveCipherKey: () async => throw error,
            recordError: (error, _) async => recorded.add(error),
            claimUnrecoverableCipherKeyReport: claim,
          ),
          throwsA(same(error)),
        );
        return recorded;
      }

      test('is reported only while the install has not reported it', () async {
        var reported = false;
        Future<bool> claimOnce() async {
          if (reported) return false;
          reported = true;
          return true;
        }

        final firstLaunch = await launch(error: keyError, claim: claimOnce);
        final secondLaunch = await launch(error: keyError, claim: claimOnce);

        expect(firstLaunch, [same(keyError)]);
        expect(secondLaunch, isEmpty);
      });

      test('is still reported when the claim cannot be checked', () async {
        final recorded = await launch(
          error: keyError,
          claim: () async => throw StateError('preferences unavailable'),
        );

        expect(recorded, [same(keyError)]);
      });

      test('does not limit how often other failures are reported', () async {
        final otherError = DatabaseCipherStorageUnavailableException(
          StateError('locked'),
        );
        var claims = 0;

        final recorded = await launch(
          error: otherError,
          claim: () async {
            claims += 1;
            return false;
          },
        );

        expect(recorded, [same(otherError)]);
        expect(claims, isZero);
      });
    });

    group('accessibility upgrade marker', () {
      const validKey =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

      test(
        'skips Keychain rewrite when upgrade marker is already set',
        () async {
          final storage = _MockSecureStorage();
          when(
            () => storage.read(key: dbCipherKeyStorageKey),
          ).thenAnswer((_) async => validKey);

          final bootstrap = DatabaseEncryptionBootstrap(
            secureStorage: storage,
            isProtectedDataAvailable: () async => true,
            ensureRuntime: () async {},
            isCipherAvailable: () => true,
            migrate: (_) async => CipherMigrationOutcome.alreadyEncrypted,
            canOpenEncryptedDatabase: (_) async => true,
            hasCompletedAccessibilityUpgrade: () async => true,
          );

          final key = await bootstrap.resolveCipherKey();

          expect(key, equals(validKey));
          verifyNever(
            () => storage.write(
              key: any(named: 'key'),
              value: any(named: 'value'),
            ),
          );
          verifyNever(() => storage.delete(key: any(named: 'key')));
        },
      );

      test('marks upgrade completed after Keychain rewrite succeeds', () async {
        final storage = _MockSecureStorage();
        final values = <String, String>{dbCipherKeyStorageKey: validKey};
        when(() => storage.read(key: any(named: 'key'))).thenAnswer(
          (invocation) async =>
              values[invocation.namedArguments[#key] as String],
        );
        when(
          () => storage.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        ).thenAnswer((invocation) async {
          values[invocation.namedArguments[#key] as String] =
              invocation.namedArguments[#value] as String;
          return;
        });
        when(() => storage.delete(key: any(named: 'key'))).thenAnswer((
          invocation,
        ) async {
          values.remove(invocation.namedArguments[#key] as String);
          return;
        });

        var markedCompleted = false;
        final bootstrap = DatabaseEncryptionBootstrap(
          secureStorage: storage,
          isProtectedDataAvailable: () async => true,
          ensureRuntime: () async {},
          isCipherAvailable: () => true,
          migrate: (_) async => CipherMigrationOutcome.alreadyEncrypted,
          canOpenEncryptedDatabase: (_) async => true,
          hasCompletedAccessibilityUpgrade: () async => markedCompleted,
          markAccessibilityUpgradeCompleted: () async {
            markedCompleted = true;
          },
        );

        final key = await bootstrap.resolveCipherKey();

        expect(key, equals(validKey));
        expect(markedCompleted, isTrue);
      });

      test(
        'does not mark upgrade completed when the primary rewrite fails',
        () async {
          final storage = _MockSecureStorage();
          final values = <String, String>{dbCipherKeyStorageKey: validKey};
          when(() => storage.read(key: any(named: 'key'))).thenAnswer(
            (invocation) async =>
                values[invocation.namedArguments[#key] as String],
          );
          when(
            () => storage.write(
              key: any(named: 'key'),
              value: any(named: 'value'),
            ),
          ).thenAnswer((invocation) async {
            final storageKey = invocation.namedArguments[#key] as String;
            // The write fails before the old item is deleted, so it survives
            // under its old accessibility class with the same key.
            if (storageKey == dbCipherKeyStorageKey) {
              throw PlatformException(code: 'write-failed');
            }
            values[storageKey] = invocation.namedArguments[#value] as String;
            return;
          });
          when(() => storage.delete(key: any(named: 'key'))).thenAnswer((
            invocation,
          ) async {
            values.remove(invocation.namedArguments[#key] as String);
            return;
          });

          var markedCompleted = false;
          final bootstrap = DatabaseEncryptionBootstrap(
            secureStorage: storage,
            isProtectedDataAvailable: () async => true,
            ensureRuntime: () async {},
            isCipherAvailable: () => true,
            migrate: (_) async => CipherMigrationOutcome.alreadyEncrypted,
            canOpenEncryptedDatabase: (_) async => true,
            hasCompletedAccessibilityUpgrade: () async => markedCompleted,
            markAccessibilityUpgradeCompleted: () async {
              markedCompleted = true;
            },
          );

          final key = await bootstrap.resolveCipherKey();

          expect(key, equals(validKey));
          expect(markedCompleted, isFalse);
        },
      );
    });
  });
}

/// What `flutter_secure_storage` 9.x on Android raises for a failed `read`:
/// a fixed code, the method name, and the Java stack trace as [details].
PlatformException _androidReadFailure(String thrown) => PlatformException(
  code: 'Exception encountered',
  message: 'read',
  details:
      '$thrown\n'
      '\tat javax.crypto.Cipher.doFinal(Cipher.java:2055)\n',
);
