// ABOUTME: Resolves the at-rest DB cipher key + runs the one-time plaintext→encrypted migration.
// ABOUTME: App-layer bootstrap; db_client never reads the keystore, so the key is injected here.

import 'dart:math';

import 'package:db_client/db_client.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:openvine/database/sqlcipher_runtime.dart';
import 'package:openvine/services/database_recovery_store.dart';
import 'package:openvine/services/secure_storage_options.dart';
import 'package:openvine/utils/startup_timing.dart';
import 'package:unified_logger/unified_logger.dart';

/// Secure-storage key for the at-rest DB cipher key.
///
/// **This name is a wire format and must never change.** It is what every
/// shipped install has written, and the primary slot older builds look in.
/// Move the key to a second slot and the older build finds nothing,
/// generates a replacement and wipes the existing database through key-loss
/// recovery; an App Store or TestFlight rollback, a downgraded macOS build, a
/// sideloaded older APK and a Shorebird patch rolled back to its release
/// baseline all reach that path. The iOS Keychain accessibility changed in
/// #9343 and the slot deliberately did not: the item is rewritten in place
/// instead, by [DatabaseEncryptionBootstrap._upgradeKeyAccessibility]. See
/// #9385. Internal builds did move it once, to [dbCipherKeyV2StorageKey], and
/// the bootstrap moves a key it finds there back.
@visibleForTesting
const dbCipherKeyStorageKey = 'db.cipher.key.v1';

/// Temporary recovery copy for the plugin's delete-then-add accessibility write.
/// Never replaces the primary slot that older builds require.
@visibleForTesting
const dbCipherKeyAccessibilityBackupStorageKey =
    'db.cipher.key.v1.accessibility_backup';

/// The slot #9380 moved the key into, deleting [dbCipherKeyStorageKey] behind
/// it, on every platform. Internal builds shipped with that design before
/// #9385 moved the key back, so on those installs the primary reads back empty
/// while the key that opens the database is here. Read only to adopt it into
/// the primary, and only on a launch that could have read the primary; never
/// written. On iOS the item carries the class named by
/// `dbCipherKeyV2IosSecureStorageOptions`.
@visibleForTesting
const dbCipherKeyV2StorageKey = 'db.cipher.key.v2';

/// Resolves the SQLite3MultipleCiphers key for the local database before the first
/// `AppDatabase` open and performs the one-time plaintext→encrypted migration.
///
/// This app-layer service reads or creates the key in [FlutterSecureStorage].
/// App startup passes the resolved key to the database connection.
/// Native runtime hooks (the cipher-availability probe, the migration, the
/// key-loss backup/recreate path) are injected so the orchestration is
/// unit-testable.
class DatabaseEncryptionBootstrap {
  DatabaseEncryptionBootstrap({
    required FlutterSecureStorage secureStorage,
    Future<bool?> Function()? isProtectedDataAvailable,
    Future<void> Function()? ensureRuntime,
    bool Function()? isCipherAvailable,
    Future<CipherMigrationOutcome> Function(String rawKeyHex)? migrate,
    Future<void> Function()? deleteDatabase,
    Future<void> Function()? onDatabaseReset,
    Future<bool> Function(String rawKeyHex)? canOpenEncryptedDatabase,
    Future<bool> Function(String rawKeyHex)? salvageDatabase,
    Future<bool> Function(String rawKeyHex)? encryptedKeyMatches,
    Future<bool> Function()? hasAlternateDatabase,
    Future<void> Function(Object error, StackTrace stack)? recordRecovery,
    Future<void> Function(DatabaseRecoveryOutcome outcome)?
    persistRecoveryOutcome,
    Future<bool> Function()? hasPendingCorruptionRecovery,
    Future<void> Function()? clearPendingCorruptionRecovery,
    Future<bool> Function()? hasCompletedAccessibilityUpgrade,
    Future<void> Function()? markAccessibilityUpgradeCompleted,
  }) : _secureStorage = secureStorage,
       _isProtectedDataAvailable =
           isProtectedDataAvailable ??
           (() => _iosProtectedDataAvailable(secureStorage)),
       _recordRecovery = recordRecovery,
       _persistRecoveryOutcome = persistRecoveryOutcome,
       _hasPendingCorruptionRecovery =
           hasPendingCorruptionRecovery ?? (() async => false),
       _clearPendingCorruptionRecovery =
           clearPendingCorruptionRecovery ?? (() async {}),
       _hasCompletedAccessibilityUpgrade =
           hasCompletedAccessibilityUpgrade ?? (() async => false),
       _markAccessibilityUpgradeCompleted =
           markAccessibilityUpgradeCompleted ?? (() async {}),
       _ensureRuntime = ensureRuntime ?? ensureSqlCipherRuntime,
       _isCipherAvailable = isCipherAvailable ?? isSqlCipherAvailable,
       _migrate =
           migrate ??
           ((rawKeyHex) => migratePlaintextToEncrypted(rawKeyHex: rawKeyHex)),
       _deleteDatabase = deleteDatabase ?? backUpAndRemoveSharedDatabase,
       _onDatabaseReset = onDatabaseReset,
       _canOpenEncryptedDatabase =
           canOpenEncryptedDatabase ??
           ((rawKeyHex) => encryptedDatabaseOpensCleanly(rawKeyHex: rawKeyHex)),
       _salvageDatabase =
           salvageDatabase ??
           ((rawKeyHex) =>
               salvageCorruptEncryptedDatabase(rawKeyHex: rawKeyHex)),
       _encryptedKeyMatches =
           encryptedKeyMatches ??
           ((rawKeyHex) => encryptedDatabaseKeyDecrypts(rawKeyHex: rawKeyHex)),
       _hasAlternateDatabase =
           hasAlternateDatabase ?? _hasAlternateDatabaseOnMac;

  /// Reads and writes [dbCipherKeyStorageKey] under the current options — on
  /// iOS `first_unlock`, see `appDbCipherKeyIosSecureStorageOptions`.
  ///
  /// One instance is enough to reach an item written before #9343 under the old
  /// accessibility: the iOS plugin leaves the accessibility out of its read
  /// query, and a write it cannot apply in place falls back to deleting the
  /// item and re-adding it. That fallback loops over six accessibility values,
  /// but only the first — `nil`, which omits `kSecAttrAccessible` from the
  /// query entirely — is what removes an item of another class. The other five
  /// pass raw `kSecAttrAccessible*` constants to the plugin's own name parser,
  /// which does not recognise them and resolves all five to `WhenUnlocked`.
  ///
  /// A delete the *app* issues does carry the class, which is why
  /// [resetEncryptedDatabaseCache] still takes a second, legacy-options
  /// instance, and why the [dbCipherKeyV2StorageKey] item is deleted with
  /// per-call options naming its own class.
  final FlutterSecureStorage _secureStorage;

  /// Whether the platform can currently decrypt `unlocked`-class data — iOS's
  /// `UIApplication.isProtectedDataAvailable`. `null` where the bootstrap has
  /// no such signal to consult (Android, web, and macOS — see
  /// [_iosProtectedDataAvailable]). Consulted before generating a key (see
  /// [_requireReadableKeystore]) and before rewriting an existing one (see
  /// [_upgradeKeyAccessibility]).
  final Future<bool?> Function() _isProtectedDataAvailable;

  final Future<void> Function() _ensureRuntime;
  final bool Function() _isCipherAvailable;
  final Future<CipherMigrationOutcome> Function(String rawKeyHex) _migrate;
  final Future<void> Function() _deleteDatabase;
  final Future<bool> Function(String rawKeyHex) _canOpenEncryptedDatabase;

  /// Attempts to salvage the local-only data from a corrupt encrypted database
  /// (rebuilding it in place under the same key) before the destructive wipe.
  /// Returns `false` on key loss or when a sound copy could not be rebuilt;
  /// [_encryptedKeyMatches] then decides whether the wipe rotates the key.
  final Future<bool> Function(String rawKeyHex) _salvageDatabase;

  /// Whether the key still decrypts the corrupt DB's schema page. Used only
  /// when salvage fails, to keep a still-valid key (so the backup stays
  /// readable) instead of rotating it. Returns `false` on genuine key loss.
  final Future<bool> Function(String rawKeyHex) _encryptedKeyMatches;
  final Future<bool> Function() _hasAlternateDatabase;

  /// Whether a previous session's runtime corruption report scheduled a
  /// recovery. When it did, [resolveCipherKey] skips [_canOpenEncryptedDatabase]
  /// and salvages unconditionally: that probe is reactive (it forces Drift's
  /// `beforeOpen` cleanup rather than a whole-DB `PRAGMA quick_check`), so it
  /// cannot see corruption confined to pages the cleanup never reads — the exact
  /// case the runtime report exists to catch. Trusting the probe here would
  /// clear the database and leave the user stuck on it indefinitely.
  final Future<bool> Function() _hasPendingCorruptionRecovery;

  /// Clears the pending-recovery flag once this launch has settled it — either
  /// by recovering, or by proving there is nothing to recover. Called on every
  /// non-throwing path so a stuck flag cannot force a salvage every launch.
  final Future<void> Function() _clearPendingCorruptionRecovery;

  /// Persisted marker indicating that [_upgradeKeyAccessibility] has already
  /// succeeded on this install, avoiding five sequential Keychain IPC calls
  /// on every subsequent cold launch.
  final Future<bool> Function() _hasCompletedAccessibilityUpgrade;
  final Future<void> Function() _markAccessibilityUpgradeCompleted;

  /// Records a startup DB recovery (salvage or wipe) as a non-fatal so the
  /// corruption rate — and a device recovering on every launch — is observable
  /// in Crashlytics. Recovery succeeds silently otherwise: it does not throw,
  /// so it never reaches the startup error reporter. Best-effort; `null` in
  /// tests that don't assert on it.
  final Future<void> Function(Object error, StackTrace stack)? _recordRecovery;

  /// Persists the completed outcome so a later support report can identify it
  /// after startup logs have rolled out of the in-memory window.
  final Future<void> Function(DatabaseRecoveryOutcome outcome)?
  _persistRecoveryOutcome;

  /// When recovery or Android restore leaves Drift empty, callers can
  /// clear local state that lives OUTSIDE the database (e.g. the DM sync
  /// cursors / `historyDrainComplete` flag in SharedPreferences). Without this
  /// the next inbox open would skip the full DM re-drain ("already complete")
  /// and leave recovered chats stranded under "Message requests". See #5304.
  final Future<void> Function()? _onDatabaseReset;

  static const _logName = 'DatabaseEncryptionBootstrap';

  /// Resolves the cipher key for the database provider, or `null` when the
  /// database should open unencrypted.
  ///
  /// Returns `null` for web (native DB encryption is out of scope, #373) and when a
  /// populated plaintext database could not be migrated this launch (the
  /// migration left it intact and retries on the next launch).
  ///
  /// Throws:
  ///
  /// * [DatabaseCipherUnavailableError] when SQLite3MultipleCiphers is not the
  ///   active SQLite build — a build misconfiguration that must fail loudly
  ///   rather than silently ship an unencrypted database.
  /// * [DatabaseCipherStorageUnavailableException] when the keystore holding
  ///   the cipher key cannot be read or written, or cannot be trusted to have
  ///   shown it, most often a launch before the device's first unlock. See the
  ///   platform note on that class.
  /// * [DatabaseCipherKeyUnrecoverableException] when Android secure storage
  ///   still holds the cipher key but can never decrypt it again.
  /// * [DatabaseUnreadableError] when the database file is structurally
  ///   corrupt. Distinct from the deferral above: that one hands back a `null`
  ///   key for a database that genuinely is readable plaintext, this one has no
  ///   readable database to hand a key for.
  /// * [DatabaseClassificationException] when SQLite could not safely identify
  ///   the existing file format. Startup fails closed and preserves both the
  ///   database and cipher key for a later retry.
  /// * [DatabaseHotJournalRecoveryError] when SQLite found a rollback journal
  ///   but could not safely replay it under the existing key, or replayed it
  ///   and could not run the integrity check afterwards. A replay that
  ///   succeeds into a damaged encrypted file is kept when it still opens and
  ///   salvaged when it does not; a damaged plaintext one goes through the
  ///   migration.
  ///
  /// Must run before the first `AppDatabase` open.
  Future<String?> resolveCipherKey() async {
    final (key, settledRecovery) = await _resolveCipherKey();
    // Only clear once this launch has actually settled the flag: it either
    // salvaged/recreated, or established there was nothing to recover. A throw
    // skips this so the flag survives for the retry, and so does a deferred
    // migration, which leaves the database untouched for the next launch.
    if (settledRecovery) {
      await _clearPendingCorruptionRecovery();
    }
    return key;
  }

  /// Resolves the key, and reports whether this launch settled the
  /// pending-corruption flag — i.e. whether the database it hands back is one
  /// recovery has finished with.
  Future<(String? key, bool settledRecovery)> _resolveCipherKey() async {
    // Web never opens an encrypted database, so there is nothing to recover
    // and nothing that could have set the flag.
    if (kIsWeb) return (null, true);

    await traceStartupStage(StartupStage.databaseRuntime, _ensureRuntime);
    if (!_isCipherAvailable()) {
      throw DatabaseCipherUnavailableError();
    }

    final (key, wasGenerated) = await traceStartupStage(
      StartupStage.databaseKey,
      _readOrCreateKey,
    );
    final outcome = await traceStartupStage(
      StartupStage.databaseMigration,
      () => _migrate(key),
    );

    switch (outcome) {
      case CipherMigrationOutcome.noDatabase:
        // Android can restore ordinary preferences without the database.
        // Its DM and follower checkpoints then describe rows we never got.
        if (defaultTargetPlatform == TargetPlatform.android) {
          await _runPostDatabaseReset(_onDatabaseReset);
        }
        return (key, true);
      case CipherMigrationOutcome.removedEmptyPlaintext:
      case CipherMigrationOutcome.migrated:
        return (key, true);
      case CipherMigrationOutcome.alreadyEncrypted:
      case CipherMigrationOutcome.encryptedButCorrupt:
        if (wasGenerated) {
          return (
            await _recoverUnusableEncryptedDatabase(key, reason: 'missing'),
            true,
          );
        }
        // A runtime corruption report from a previous session bypasses the
        // probe: it is reactive by design and already failed to see this
        // corruption once, so asking it again would just clear the database and
        // strand the user on it for another session.
        if (!await _hasPendingCorruptionRecovery() &&
            await traceStartupStage(
              StartupStage.databaseProbe,
              () => _canOpenEncryptedDatabase(key),
            )) {
          // A replayed journal that failed quick_check is kept like any
          // database whose damage the probe cannot see: salvage keeps only the
          // local-only tables, so it would lose more than the damage does.
          if (outcome == CipherMigrationOutcome.encryptedButCorrupt) {
            await _reportRecovery(
              'kept a database whose journal replay failed quick_check',
            );
          }
          return (key, true);
        }
        // The key either no longer opens the DB (stale) or opens it but
        // on-disk corruption surfaced when the Drift startup cleanup ran. Before
        // the destructive wipe, try to salvage the local-only data (drafts,
        // clips, pending queues) into a fresh DB rebuilt in place under the SAME
        // key. Local-only data cannot be re-fetched from relays, so preserving
        // it matters. Salvage returns false on key loss (nothing decryptable)
        // or a failure to rebuild a sound copy; the wipe below handles both.
        if (await _salvageDatabase(key)) {
          Log.warning(
            'Recovered a corrupt encrypted database by salvaging local-only '
            'data into a fresh database; the corrupt file was backed up. DMs '
            'and relay-backed caches resync.',
            name: _logName,
          );
          await _reportRecovery('salvaged local-only data into a fresh DB');
          await _persistOutcome(DatabaseRecoveryOutcome.salvaged);
          await _runPostDatabaseReset(_onDatabaseReset);
          return (key, true);
        }
        // Salvage failed. Only rotate the cipher key when it genuinely cannot
        // decrypt the file: rotating a still-valid key would overwrite the only
        // key that can read the `.pre_key_loss_wipe_backup` we are about to
        // create, silently breaking the "backup stays readable" guarantee. A
        // decryptable-but-unsalvageable DB (transient salvage failure, or a
        // rebuilt copy that failed its own integrity check) is recreated under
        // the SAME key so the backup stays recoverable.
        if (await _encryptedKeyMatches(key)) {
          return (
            await _recoverUnusableEncryptedDatabase(
              key,
              reason: 'corrupt and unsalvageable (key still valid)',
            ),
            true,
          );
        }
        final replacementKey = generateCipherKeyHex();
        await _writeCipherKey(replacementKey);
        return (
          await _recoverUnusableEncryptedDatabase(
            replacementKey,
            reason: 'key loss',
          ),
          true,
        );
      case CipherMigrationOutcome.failed:
        Log.warning(
          'At-rest DB migration did not complete; opening plaintext this '
          'launch and retrying next launch.',
          name: _logName,
        );
        // The database is left exactly as it was for the next launch to retry,
        // so nothing was settled. Preserving the flag matters: a corruption
        // report that arrived while the migration was deferred is the only
        // signal that forces the salvage once the retry finally classifies the
        // file as encrypted.
        return (null, false);
      case CipherMigrationOutcome.unreadable:
        // Deliberately NOT the deferral above: the file is structurally
        // corrupt, so returning `null` would open an unusable database and
        // break every statement for the whole session — the exact
        // silent-null-key state #5301 forbids — and the outcome is a property
        // of the bytes, so no later launch recovers on its own. Fail closed
        // instead; the startup failure screen offers the reset. See #6897.
        throw const DatabaseUnreadableError();
    }
  }

  Future<(String, bool)> _readOrCreateKey() async {
    var existing = await _readCipherKey(
      _secureStorage,
      dbCipherKeyStorageKey,
    );
    if (existing == null) {
      // A locked read can return null just before the device unlocks. A
      // successful availability check says nothing about that earlier read.
      // Confirm absence before adopting any other key, including a backup.
      await _requireReadableKeystore();
      existing = await _readCipherKey(_secureStorage, dbCipherKeyStorageKey);
    }
    if (existing != null) {
      if (_isValidCipherKey(existing)) {
        await _upgradeKeyAccessibility(existing);
        return (existing, false);
      }
      // A value that read back but is not a key proves the keystore answered,
      // so this is a corrupt item rather than one it refused to hand over.
      return (await _createKey(), true);
    }
    // An interrupted accessibility rewrite may have removed the primary.
    // Recover it before treating an empty primary as key loss. A failed read
    // or restore fails closed and leaves the recovery copy for the next launch.
    final backup = await _readCipherKey(
      _secureStorage,
      dbCipherKeyAccessibilityBackupStorageKey,
    );
    if (backup != null && _isValidCipherKey(backup)) {
      Log.warning(
        'Restoring the DB cipher key from its recovery copy: an earlier '
        'accessibility rewrite did not finish.',
        name: _logName,
      );
      await _restorePrimaryKey(backup);
      return (backup, false);
    }
    // While the device is locked, an empty primary may be one the Keychain
    // would not hand over. Adopting `.v2` could then write an earlier build's
    // key over it, so neither slot is acted on until a launch that could read.
    await _requireReadableKeystore();
    // An install that ran #9380 moved the key to `.v2` and deleted the
    // primary, so an empty primary is not yet key loss there either. Checked
    // after the recovery copy, which is this build's own record of its primary
    // and so newer than anything an earlier build left behind.
    final moved = await _readCipherKey(_secureStorage, dbCipherKeyV2StorageKey);
    if (moved != null && _isValidCipherKey(moved)) {
      Log.warning(
        'Adopting the DB cipher key from the .v2 slot an earlier build moved '
        'it to.',
        name: _logName,
      );
      await _adoptV2Key(moved);
      return (moved, false);
    }
    return (await _createKey(), true);
  }

  Future<String> _createKey() async {
    final key = generateCipherKeyHex();
    await _writeCipherKey(key);
    return key;
  }

  /// Moves a key an earlier build left in [dbCipherKeyV2StorageKey] back into
  /// the primary slot, where every build before and after #9380 looks.
  ///
  /// The primary is written and verified first. If that fails, startup fails
  /// closed and `.v2` stays where it was, so the next launch adopts it then.
  /// Only a verified primary lets `.v2` go, and that removal is best-effort:
  /// both slots then hold the same key, and the primary wins every later read.
  Future<void> _adoptV2Key(String key) async {
    await _restorePrimaryKey(key);
    try {
      await _deleteV2Slot(_secureStorage);
    } on Object catch (error) {
      Log.warning(
        'Could not remove the DB cipher key from the .v2 slot; the verified '
        'primary holds the same key.',
        name: _logName,
        error: error,
      );
    }
  }

  /// Rewrites [key] into the slot it already occupies so the stored item
  /// carries the current iOS accessibility class.
  ///
  /// A key written before #9343 sits under `unlocked`, which the Keychain
  /// refuses whenever the device is locked (#9343). The plugin cannot report
  /// which class an existing item carries and its `read` does not filter on
  /// one, so there is nothing to test. The rewrite is repeated on each launch
  /// until it succeeds once; a persisted marker then skips it, and a database
  /// reset clears that marker. It is idempotent: the plugin's iOS write puts
  /// the accessibility into its `SecItemUpdate` query, so an item already
  /// under the current class updates in place, and only a mismatched one takes
  /// the delete-and-re-add path.
  ///
  /// Rewriting in place, rather than moving the key to a new slot, is what
  /// keeps a rollback non-destructive — see [dbCipherKeyStorageKey].
  ///
  /// Skip while protected data is unavailable. Before touching the primary,
  /// persist and read back a recovery copy under the current options. The
  /// plugin can delete the primary before an add fails or the process exits.
  /// Restore the primary after a caught failure; an interrupted launch restores
  /// it from the recovery copy on next startup. Startup fails closed if that
  /// restoration cannot complete. Older builds still read only the primary,
  /// so a rollback during an interrupted rewrite remains unsupported until a
  /// successful launch of this build restores it.
  Future<void> _upgradeKeyAccessibility(String key) async {
    if (await _hasCompletedAccessibilityUpgrade()) return;
    if (await _isProtectedDataAvailable() != true) return;
    try {
      await _secureStorage.write(
        key: dbCipherKeyAccessibilityBackupStorageKey,
        value: key,
      );
      if (await _readCipherKey(
            _secureStorage,
            dbCipherKeyAccessibilityBackupStorageKey,
          ) !=
          key) {
        throw StateError('the recovery copy did not read back');
      }
    } on Object catch (error) {
      // The primary has not been touched, so deferring is safe.
      Log.warning(
        'Deferred the DB cipher key accessibility rewrite: its recovery copy '
        'could not be verified. A launch while the device is locked may '
        'still fail until the rewrite succeeds.',
        name: _logName,
        error: error,
      );
      return;
    }
    final rewritten = await _restorePrimaryKey(key);
    // A failed write that left the old item readable proves availability,
    // not the new accessibility class. Retry the rewrite next launch.
    if (!rewritten) return;
    try {
      await _markAccessibilityUpgradeCompleted();
    } on Object catch (error) {
      Log.warning(
        'Could not persist DB cipher key accessibility upgrade marker '
        '(non-fatal): $error',
        name: _logName,
      );
    }
  }

  /// Leaves the recovery copy intact until the primary has been verified.
  ///
  /// Returns whether a write of the primary succeeded. `false` means the first
  /// write failed and the old item, still readable, was kept as it was.
  Future<bool> _restorePrimaryKey(String key) async {
    var wrote = false;
    try {
      try {
        await _secureStorage.write(key: dbCipherKeyStorageKey, value: key);
        wrote = true;
      } on Object {
        // An error need not mean the old item survived. Retry if it did not,
        // retaining the durable recovery copy through both attempts.
        if (await _readCipherKey(_secureStorage, dbCipherKeyStorageKey) !=
            key) {
          await _secureStorage.write(key: dbCipherKeyStorageKey, value: key);
          wrote = true;
        }
      }
      if (await _readCipherKey(_secureStorage, dbCipherKeyStorageKey) != key) {
        throw StateError('DB cipher key restoration did not persist');
      }
    } on Object catch (error, stack) {
      Error.throwWithStackTrace(
        DatabaseCipherStorageUnavailableException(error),
        stack,
      );
    }
    try {
      await _deleteStoredCipherKey(
        _secureStorage,
        dbCipherKeyAccessibilityBackupStorageKey,
      );
    } on Object catch (error) {
      // The copy holds the verified primary's key, and every write of a
      // different key deletes it first, so a leftover is harmless. Failing
      // startup over it would lock the user out of a key that works.
      Log.warning(
        'Could not remove the DB cipher key recovery copy; the verified '
        'primary is in use.',
        name: _logName,
        error: error,
      );
    }
    return wrote;
  }

  /// Refuses to act on an empty primary slot while the platform cannot decrypt
  /// `unlocked`-class data.
  ///
  /// On the Keychain backends an item the current device state cannot decrypt
  /// reads back as `null`, not as a throw: `flutter_secure_storage`'s iOS
  /// `read` drops the `errSecInteractionNotAllowed` (-25308) status when it
  /// retries the query as synchronizable, and that retry reports "not found".
  /// So before the device's first unlock — or, for a key still under the
  /// `unlocked` class because [_upgradeKeyAccessibility] has not run yet,
  /// whenever the device is locked — an absent key is indistinguishable from
  /// one that is merely locked away. Generating a replacement then would
  /// strand the database the real key opens (#9343). Adopting the
  /// [dbCipherKeyV2StorageKey] key then could write an earlier build's key
  /// over it: whether the plugin's delete-then-add reaches a locked item has
  /// never been tested on a device, so nothing here relies on it failing.
  ///
  /// Throws [DatabaseCipherStorageUnavailableException] in that state; the
  /// launch fails closed and the next unlocked launch reads the key as usual.
  /// A `null` probe means the platform has no protected-data notion (Android,
  /// web), where a `null` read has to be trusted — see the platform note on
  /// [DatabaseCipherStorageUnavailableException].
  Future<void> _requireReadableKeystore() async {
    if (await _isProtectedDataAvailable() ?? true) return;
    throw DatabaseCipherStorageUnavailableException(
      const ProtectedDataUnavailableException(),
    );
  }

  /// The default probe, iOS only. macOS also answers
  /// `isCupertinoProtectedDataAvailable` (macOS 12+), but its plugin reports
  /// individual read errors directly. A wrong `false` from the probe could
  /// prevent a fresh install from creating a key.
  static Future<bool?> _iosProtectedDataAvailable(
    FlutterSecureStorage storage,
  ) async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return null;
    return storage.isCupertinoProtectedDataAvailable();
  }

  /// Reads the stored cipher key, translating a platform secure-storage
  /// failure into [DatabaseCipherStorageUnavailableException], or into
  /// [DatabaseCipherKeyUnrecoverableException] when Android can never decrypt
  /// the stored value again. On macOS, checks the accessibility class used by
  /// the iPad app when the default query returns no item.
  ///
  /// Rethrows rather than degrading a failed read into "no key stored": the
  /// caller would generate a replacement and overwrite the only key that can
  /// open the existing database. Covers failures that surface as a thrown
  /// platform error; the ones that surface as `null` are caught by
  /// [_requireReadableKeystore] instead.
  Future<String?> _readCipherKey(
    FlutterSecureStorage storage,
    String storageKey,
  ) async {
    try {
      final value = await storage.read(key: storageKey);
      if (value != null) return value;

      final iPadOptions = _iPadCipherKeyOptionsOnMac(storage, storageKey);
      if (iPadOptions == null) return null;
      return await storage.read(key: storageKey, mOptions: iPadOptions);
    } on Object catch (error, stack) {
      Error.throwWithStackTrace(
        _isUndecryptableAndroidSecureStorageRead(error)
            ? DatabaseCipherKeyUnrecoverableException(error)
            : DatabaseCipherStorageUnavailableException(error),
        stack,
      );
    }
  }

  Future<void> _writeCipherKey(String key) async {
    try {
      if (await _hasAlternateDatabase()) {
        throw StateError(
          'Another Mac database may still depend on the stored cipher key',
        );
      }
      // Do not let an obsolete recovery copy, or a key an earlier build left
      // in `.v2`, resurrect a previous key after a later interrupted
      // replacement.
      await _deleteStoredCipherKey(
        _secureStorage,
        dbCipherKeyAccessibilityBackupStorageKey,
      );
      await _deleteV2Slot(_secureStorage);
      final iPadOptions = _iPadCipherKeyOptionsOnMac(
        _secureStorage,
        dbCipherKeyStorageKey,
      );
      final hasIPadKey =
          iPadOptions != null &&
          await _secureStorage.containsKey(
            key: dbCipherKeyStorageKey,
            mOptions: iPadOptions,
          );
      await _secureStorage.write(
        key: dbCipherKeyStorageKey,
        value: key,
        mOptions: hasIPadKey ? iPadOptions : null,
      );
      // Migration and terminal recovery must never proceed with a key that
      // the next launch cannot retrieve.
      if (await _readCipherKey(_secureStorage, dbCipherKeyStorageKey) != key) {
        throw StateError('The new database key did not persist');
      }
    } on DatabaseCipherStorageUnavailableException {
      rethrow;
    } on DatabaseCipherKeyUnrecoverableException {
      rethrow;
    } on Object catch (error, stack) {
      Error.throwWithStackTrace(
        DatabaseCipherStorageUnavailableException(error),
        stack,
      );
    }
  }

  Future<String> _recoverUnusableEncryptedDatabase(
    String key, {
    required String reason,
  }) async {
    // Terminal recovery (#570 §6): the DB could not be used and could not be
    // salvaged. It is backed up (not hard-deleted) and recreated under [key] —
    // which the caller has either rotated (genuine key loss) or kept unchanged
    // (decryptable-but-unsalvageable corruption, so the backup stays readable).
    // Local-only data is preserved in the backup; DMs resync from relays.
    Log.warning(
      'Encrypted database is unrecoverable ($reason). Backing it up and '
      'recreating.',
      name: _logName,
    );
    await _deleteDatabase();
    await _reportRecovery('backed up + recreated ($reason)');
    await _persistOutcome(switch (reason) {
      'missing' => DatabaseRecoveryOutcome.recreatedMissingKey,
      'key loss' => DatabaseRecoveryOutcome.recreatedKeyLoss,
      _ => DatabaseRecoveryOutcome.recreatedCorrupt,
    });
    await _runPostDatabaseReset(_onDatabaseReset);
    return key;
  }

  /// Records a recovery as a non-fatal Crashlytics event. Best-effort: a
  /// reporting failure must never fail startup now that recovery has succeeded.
  Future<void> _reportRecovery(String reason) async {
    try {
      await _recordRecovery?.call(
        DatabaseRecoveryEvent(reason),
        StackTrace.current,
      );
    } on Object catch (e) {
      Log.warning('Recovery reporting failed (non-fatal): $e', name: _logName);
    }
  }

  Future<void> _persistOutcome(DatabaseRecoveryOutcome outcome) async {
    try {
      await _persistRecoveryOutcome?.call(outcome);
    } on Object catch (error) {
      Log.warning(
        'Recovery outcome persistence failed (non-fatal): $error',
        name: _logName,
      );
    }
  }
}

/// Non-fatal marker recorded to Crashlytics when the startup DB recovery runs
/// (salvage or wipe), so the corruption/recovery rate — and a device recovering
/// on every launch — is observable. Not a programming error; it carries only
/// the recovery [reason] and never embeds key material or DB contents.
class DatabaseRecoveryEvent implements Exception {
  DatabaseRecoveryEvent(this.reason);

  final String reason;

  @override
  String toString() => 'DatabaseRecoveryEvent: $reason';
}

/// Thrown when the platform secure storage holding the DB cipher key cannot be
/// read or written during startup.
///
/// The key material is intact and only unreachable right now. The common cause
/// is a launch while the device is still locked — a push, a background fetch
/// or a prewarmed launch before the first unlock after boot — where the
/// Keychain refuses the read. The refusal surfaces either as a thrown platform
/// error or, because the iOS plugin drops the status on its read path, as a
/// `null` read while protected data is unavailable; [cause] is then a
/// [ProtectedDataUnavailableException].
///
/// Distinct from a corrupt or key-mismatched database, and deliberately NOT
/// repairable by clearing the local cache: that path deletes the cipher key
/// this error merely failed to reach, turning a transient lock into permanent
/// data loss. See [shouldRepairLocalDatabaseCacheAfterBootstrapError].
///
/// Platform note: the Keychain backends (iOS, macOS) either throw, or report
/// protected data unavailable next to a `null` read. Android has no such
/// signal: when its keystore cannot start EncryptedSharedPreferences, the
/// plugin falls back to its own cipher, and a key it never wrote there reads
/// back `null`, which this bootstrap cannot tell apart from a fresh install.
/// An Android read that throws does land here, except for the one failure
/// proven permanent, which is [DatabaseCipherKeyUnrecoverableException].
class DatabaseCipherStorageUnavailableException implements Exception {
  DatabaseCipherStorageUnavailableException(this.cause);

  /// The underlying platform failure, typically a `PlatformException` raised by
  /// `flutter_secure_storage`.
  final Object cause;

  @override
  String toString() =>
      'DatabaseCipherStorageUnavailableException: '
      'secure storage is unavailable ($cause)';
}

/// Thrown when Android secure storage still holds the DB cipher key but can
/// never decrypt it again, so the encrypted database it opens is lost.
///
/// Unlike [DatabaseCipherStorageUnavailableException], nothing here heals on a
/// later launch: every launch reads the same undecryptable value and fails the
/// same way. See [_isUndecryptableAndroidSecureStorageRead] for why the
/// failure is permanent and which platform errors are classified as this.
///
/// Startup still fails closed on it. The bootstrap deletes and rotates nothing
/// on its own, and [shouldRepairLocalDatabaseCacheAfterBootstrapError] refuses
/// it, so no launch that merely looks normal wipes anything. The failure screen
/// offers the reset instead, and only after the user confirms does it back up
/// the database, delete the unreadable key and let the next launch start
/// fresh under a new one.
class DatabaseCipherKeyUnrecoverableException implements Exception {
  DatabaseCipherKeyUnrecoverableException(this.cause);

  /// The `PlatformException` `flutter_secure_storage` raised for the read.
  final Object cause;

  @override
  String toString() =>
      'DatabaseCipherKeyUnrecoverableException: secure storage can no longer '
      'decrypt the stored database cipher key ($cause)';
}

/// Whether [error] is `flutter_secure_storage`'s Android read failing a
/// padding or authentication-tag check: the stored value is there, but the key
/// the plugin now holds did not encrypt it and never will.
///
/// On Android the plugin (9.x) reports every native failure as a
/// `PlatformException` whose code is `Exception encountered`, whose message is
/// the method name, and whose details are the Java stack trace, beginning with
/// the thrown exception. When EncryptedSharedPreferences cannot start, the
/// plugin stores values under its own cipher instead: an AES key, wrapped by
/// an Android Keystore RSA key, in its own SharedPreferences file. When that
/// unwrap fails, it generates a new AES key and writes it over the stored one.
/// Every value encrypted under the old key then fails `Cipher.doFinal` with
/// `BadPaddingException` (BoringSSL `BAD_DECRYPT`), and since the old key
/// exists nowhere any more, so does every later read of it.
///
/// Matches only the software decrypt failures a mismatched key produces:
/// `javax.crypto.BadPaddingException` and its subclass `AEADBadTagException`.
/// Keystore errors that can be transient — `KeyStoreException`,
/// `InvalidKeyException`, `ProviderException`, an unavailable keystore daemon
/// — do not match and stay [DatabaseCipherStorageUnavailableException]. So
/// does `KeyPermanentlyInvalidatedException`: the plugin swallows it during
/// setup, which is what leads to the regenerated key above, and never raises
/// it from a read.
///
/// Never matches on iOS or macOS. Their plugins raise Keychain status codes,
/// and a refused Keychain read is the device-locked case that heals on the
/// next unlocked launch (#9343).
bool _isUndecryptableAndroidSecureStorageRead(Object error) {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
  if (error is! PlatformException) return false;
  if (error.code != 'Exception encountered' || error.message != 'read') {
    return false;
  }
  final details = error.details;
  return details is String &&
      (details.startsWith('javax.crypto.BadPaddingException') ||
          details.startsWith('javax.crypto.AEADBadTagException'));
}

/// The [DatabaseCipherStorageUnavailableException.cause] recorded when every
/// cipher-key slot read back empty while the device has not been unlocked
/// since boot, so the bootstrap refused to generate a replacement key.
///
/// Not a platform error: the Keychain reported nothing wrong, it merely could
/// not be trusted to have shown an existing item. Named separately so a
/// Crashlytics reader can tell this refusal from a `-25308` that the platform
/// did raise.
class ProtectedDataUnavailableException implements Exception {
  const ProtectedDataUnavailableException();

  @override
  String toString() =>
      'ProtectedDataUnavailableException: the cipher key read back empty '
      'while protected data was unavailable (device locked), so an absent '
      'key cannot be told apart from one the Keychain refused to read; '
      'refusing to generate a replacement';
}

/// Thrown when the local database file exists but is structurally corrupt: a
/// legible SQLite header over pages that fail with `SQLITE_CORRUPT`, so the file
/// is neither usable plaintext nor recognizably encrypted.
///
/// Not a key problem — an encrypted file reports `SQLITE_NOTADB` and takes the
/// salvage/recreate path instead. The stored cipher key is nonetheless kept
/// because nothing here proves it stale; the reset path decides what to do with
/// the damaged plaintext-shaped file.
///
/// Fails startup on purpose. The alternative the bootstrap used to take was to
/// hand back a `null` key and let the app open the damaged file anyway, which
/// looked like a normal launch and then failed every statement in the session
/// (#6897). Because the outcome depends only on the bytes on disk, the "retry
/// next launch" that the deferral promises never arrives.
class DatabaseUnreadableError implements Exception {
  const DatabaseUnreadableError();

  /// Names `SQLITE_CORRUPT` so a Crashlytics reader sees the underlying result
  /// code without the statement that raised it. That also puts this message
  /// inside the corruption allowlist in
  /// [shouldRepairLocalDatabaseCacheAfterBootstrapError], which is why that
  /// function has to deny this type before it reaches the message match.
  @override
  String toString() =>
      'DatabaseUnreadableError: the local database is damaged beyond '
      'classification (SQLITE_CORRUPT under a legible SQLite header); it is '
      'neither readable plaintext nor an encrypted database.';
}

class DatabaseCipherUnavailableError extends StateError {
  DatabaseCipherUnavailableError()
    : super(
        'SQLite3MultipleCiphers is not active; refusing to start with an '
        'unencrypted local database. Verify package:sqlite3 hooks select '
        'sqlite3mc and no dependency links plain sqlite3.',
      );
}

/// Resolves the startup DB cipher key and fails closed on bootstrap errors.
///
/// Native app startup must not continue with a `null` cipher key after a
/// secure-storage or cipher bootstrap failure: an existing encrypted DB
/// would be opened as plaintext and repeatedly surface SQLITE_NOTADB. Web and
/// intentional plaintext migration deferrals still return `null` from
/// [resolveCipherKey] — but only when the plaintext database is actually
/// readable; a damaged one throws [DatabaseUnreadableError] rather than
/// inheriting that carve-out (#6897).
///
/// A [DatabaseCipherKeyUnrecoverableException] is logged on every launch but
/// passed to [recordError] only while [claimUnrecoverableCipherKeyReport]
/// returns `true`, which the app makes once per install. It is an expected
/// device state rather than a defect, and it repeats on every launch until the
/// user resets, so reporting each launch would only count restarts. One report
/// keeps the rate visible per install. Without the callback, or when it
/// throws, it is reported like any other failure.
Future<String?> resolveStartupDatabaseCipherKey({
  required Future<String?> Function() resolveCipherKey,
  required Future<void> Function(Object error, StackTrace stack) recordError,
  Future<bool> Function()? claimUnrecoverableCipherKeyReport,
}) async {
  try {
    return await resolveCipherKey();
  } catch (error, stack) {
    try {
      if (await _shouldRecordBootstrapFailure(
        error,
        claimUnrecoverableCipherKeyReport,
      )) {
        await recordError(error, stack);
      }
    } catch (_) {
      // Startup still needs to fail with the bootstrap root cause even if
      // telemetry is unavailable during early app initialization.
    }
    Error.throwWithStackTrace(error, stack);
  }
}

Future<bool> _shouldRecordBootstrapFailure(
  Object error,
  Future<bool> Function()? claimUnrecoverableCipherKeyReport,
) async {
  if (error is! DatabaseCipherKeyUnrecoverableException) return true;
  Log.error(
    'Secure storage can no longer decrypt the database cipher key. The '
    'failure screen offers a reset; nothing is deleted without it.',
    name: DatabaseEncryptionBootstrap._logName,
    error: error,
  );
  if (claimUnrecoverableCipherKeyReport == null) return true;
  try {
    return await claimUnrecoverableCipherKeyReport();
  } on Object catch (claimError) {
    Log.warning(
      'Could not check whether this install already reported its '
      'undecryptable database cipher key; reporting it: $claimError',
      name: DatabaseEncryptionBootstrap._logName,
    );
    return true;
  }
}

bool _isValidCipherKey(String value) =>
    RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(value);

Future<bool> _hasAlternateDatabaseOnMac() async =>
    defaultTargetPlatform == TargetPlatform.macOS &&
    await hasAlternateMacOsSharedDatabase();

const _sqliteCorrupt = 11;
const _sqliteNotADb = 26;

/// Returns whether a startup bootstrap failure is safe to repair by backing up
/// the local encrypted DB cache and retrying once.
///
/// Keep this as an allowlist. Secure-storage, SQLite3MultipleCiphers linkage,
/// and other transient startup failures must fail closed because deleting or
/// rotating the DB cipher key can make an otherwise recoverable encrypted DB
/// unusable.
bool shouldRepairLocalDatabaseCacheAfterBootstrapError(Object error) {
  if (error is DatabaseCipherUnavailableError) return false;
  if (error is DatabaseClassificationException) return false;
  if (error is DatabaseHotJournalRecoveryError) return false;
  // The database is fine; only the keystore holding its key was unreachable.
  // Repairing would delete that key and strand a recoverable database.
  if (error is DatabaseCipherStorageUnavailableException) return false;
  // Permanent, so a repair would not strand anything, but deleting the user's
  // local-only data stays their decision: the failure screen offers the same
  // reset behind a confirmation instead of a wipe on a launch that looked
  // normal.
  if (error is DatabaseCipherKeyUnrecoverableException) return false;
  // Load-bearing: this message names SQLITE_CORRUPT, so it would otherwise
  // match the allowlist below and auto-repair. The database really is unusable,
  // but the repair rotates the cipher key, and nothing here proves the stored
  // one is stale. The failure screen offers a diagnosis-aware reset instead, so
  // the user chooses the data loss instead of a silent wipe on a launch that
  // looked normal.
  if (error is DatabaseUnreadableError) return false;

  final message = error.toString();
  return message.contains('SqliteException($_sqliteNotADb)') ||
      message.contains('SqliteException($_sqliteCorrupt)') ||
      message.contains('SQLITE_NOTADB') ||
      message.contains('SQLITE_CORRUPT') ||
      message.contains('database disk image is malformed') ||
      message.contains('file is not a database');
}

/// Backs up the encrypted local database cache so the next bootstrap creates a
/// fresh one.
///
/// [deleteCipherKey] additionally removes the DB cipher key (and nothing else
/// from the keystore). The key lives in one slot, but on iOS the plugin puts
/// the accessibility into its delete query, so the delete is issued twice: once
/// through [secureStorage] for the current class and once through
/// [legacySecureStorage] for the pre-#9343 one, which an item still carries
/// until [DatabaseEncryptionBootstrap] has rewritten it. Deleting a key that is
/// already gone is a no-op, so the second call is free. The recovery copy and
/// the [dbCipherKeyV2StorageKey] slot go too, first: the bootstrap adopts
/// either one when the primary is empty, so a reset that left one behind would
/// hand the old key to the next launch. Pass
/// `false` when the caller cannot prove the stored key is stale: the backup
/// this call leaves behind is encrypted under that key, so deleting it makes
/// the backup permanently unreadable — while a retained key opens a fresh
/// database just as well as a rotated one.
/// On macOS, a second database in the same sandbox can still use the shared
/// key, so the reset preserves the key whenever that database exists.
///
/// [deleteDatabase] overrides that backup step. Callers that have proved the
/// file is plaintext-shaped pass [deleteSharedDatabase] via
/// [resetUnreadablePlaintextDatabaseCache], which leaves no backup at all.
Future<void> resetEncryptedDatabaseCache({
  required FlutterSecureStorage secureStorage,
  required FlutterSecureStorage legacySecureStorage,
  bool deleteCipherKey = true,
  @visibleForTesting Future<bool> Function()? hasAlternateDatabase,
  Future<void> Function()? deleteDatabase,
  Future<void> Function()? onDatabaseReset,
  DatabaseRecoveryOutcome? recoveryOutcome,
  Future<void> Function(DatabaseRecoveryOutcome outcome)?
  persistRecoveryOutcome,
}) async {
  final shouldDeleteCipherKey =
      deleteCipherKey &&
      !await (hasAlternateDatabase ?? _hasAlternateDatabaseOnMac)();
  await (deleteDatabase ?? backUpAndRemoveSharedDatabase)();
  if (shouldDeleteCipherKey) {
    // Delete auxiliary/legacy copies before the primary. A failed cleanup
    // must not leave a stale fallback as the only surviving key (#9389).
    await _deleteStoredCipherKey(
      secureStorage,
      dbCipherKeyAccessibilityBackupStorageKey,
    );
    await _deleteV2Slot(secureStorage);
    await legacySecureStorage.delete(key: dbCipherKeyStorageKey);
    await _deleteStoredCipherKey(secureStorage, dbCipherKeyStorageKey);
  }
  if (recoveryOutcome != null) {
    try {
      await persistRecoveryOutcome?.call(recoveryOutcome);
    } on Object catch (error) {
      Log.warning(
        'Manual recovery outcome persistence failed (non-fatal): $error',
        name: DatabaseEncryptionBootstrap._logName,
      );
    }
  }
  await _runPostDatabaseReset(onDatabaseReset);
}

/// Deletes an unreadable plaintext-shaped database without preserving it.
///
/// [DatabaseUnreadableError] proves the current file is not an encrypted DB:
/// it has a legible SQLite header and structural corruption. Backing it up under
/// the key-loss suffix would leave plaintext at rest after the reset, so this
/// path keeps the cipher key but hard-deletes the database and sidecars.
Future<void> resetUnreadablePlaintextDatabaseCache({
  required FlutterSecureStorage secureStorage,
  required FlutterSecureStorage legacySecureStorage,
  @visibleForTesting Future<void> Function()? deleteDatabase,
  Future<void> Function()? onDatabaseReset,
  Future<void> Function(DatabaseRecoveryOutcome outcome)?
  persistRecoveryOutcome,
}) => resetEncryptedDatabaseCache(
  secureStorage: secureStorage,
  legacySecureStorage: legacySecureStorage,
  deleteCipherKey: false,
  deleteDatabase: deleteDatabase ?? deleteSharedDatabase,
  onDatabaseReset: onDatabaseReset,
  recoveryOutcome: DatabaseRecoveryOutcome.recreatedUnreadable,
  persistRecoveryOutcome: persistRecoveryOutcome,
);

/// Deletes [dbCipherKeyV2StorageKey] from [storage].
///
/// On iOS the plugin puts the accessibility into its delete query, so the call
/// names the class #9380 wrote the item under; the item survives a delete that
/// names any other. macOS needs both the class its own earlier builds used and
/// the class left by the iPad app. Android uses the existing storage options.
Future<void> _deleteV2Slot(FlutterSecureStorage storage) =>
    _deleteStoredCipherKey(
      storage,
      dbCipherKeyV2StorageKey,
      iOptions: dbCipherKeyV2IosSecureStorageOptions(),
    );

Future<void> _deleteStoredCipherKey(
  FlutterSecureStorage storage,
  String storageKey, {
  IOSOptions? iOptions,
}) async {
  await storage.delete(key: storageKey, iOptions: iOptions);
  final iPadOptions = _iPadCipherKeyOptionsOnMac(storage, storageKey);
  if (iPadOptions != null) {
    await storage.delete(key: storageKey, mOptions: iPadOptions);
  }
}

/// The native Mac App Store app shares the iPad app's data-protection Keychain
/// group. The macOS plugin filters reads, updates and deletes by accessibility,
/// but Keychain rejects an add if the same item exists in another class.
/// Try the class the iPad app wrote before treating a database key as absent.
MacOsOptions? _iPadCipherKeyOptionsOnMac(
  FlutterSecureStorage storage,
  String storageKey,
) {
  if (defaultTargetPlatform != TargetPlatform.macOS) return null;
  final options = storage.mOptions;
  if (options.toMap()['useDataProtectionKeyChain'] != 'true') return null;
  return options.copyWith(
    accessibility: storageKey == dbCipherKeyV2StorageKey
        ? KeychainAccessibility.first_unlock_this_device
        : KeychainAccessibility.first_unlock,
  );
}

Future<void> _runPostDatabaseReset(
  Future<void> Function()? onDatabaseReset,
) async {
  // The Drift DB is now empty but SharedPreferences survives, so the DM sync
  // cursors / `historyDrainComplete` flag would make the next inbox open skip
  // the full re-drain and strand recovered chats under "Message requests".
  // Clear DM sync state so recovery re-runs against the fresh DB. See #5304.
  //
  // Best-effort: a SharedPreferences IO failure here only re-strands requests
  // (itself healed by the drain-version bump) and must not escalate into a hard
  // cipher-key-resolution failure now that the DB has already been recreated.
  try {
    await onDatabaseReset?.call();
  } on Object catch (e) {
    Log.warning(
      'Post-recreate DM sync-state reset failed (non-fatal): $e',
      name: DatabaseEncryptionBootstrap._logName,
    );
  }
}

/// Generates a 64-character hex (raw 32-byte) cipher key from a CSPRNG.
///
/// Uses [Random.secure]; the key is never logged or derived from anything
/// guessable.
@visibleForTesting
String generateCipherKeyHex() {
  final rng = Random.secure();
  final bytes = Uint8List(32);
  for (var i = 0; i < bytes.length; i++) {
    bytes[i] = rng.nextInt(256);
  }
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}
