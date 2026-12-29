// ABOUTME: Secure key storage with hardware-backed security and memory-safe
// ABOUTME: containers. Production-grade cryptographic key protection.

import 'dart:async';
import 'dart:io' if (dart.library.html) 'stubs/platform_stub.dart';

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';
import 'package:nostr_key_manager/src/nsec_bunker_client.dart';
import 'package:nostr_key_manager/src/platform_secure_storage.dart';
import 'package:nostr_key_manager/src/secure_key_container.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

final _log = Logger('SecureKeyStorage');

/// Serializes a generated owner's complete PRIMARY persistence operation.
///
/// The callback receives public identity only and must invoke [persist] once.
typedef PrimaryKeyPersistenceGuard =
    Future<void> Function(String ownerPubkey, Future<void> Function() persist);

/// Exception thrown by secure key storage operations.
///
/// REFACTORED: Removed ChangeNotifier - uses pure state management.
class SecureKeyStorageException implements Exception {
  /// Creates a new [SecureKeyStorageException].
  const SecureKeyStorageException(this.message, {this.code});

  /// The error message.
  final String message;

  /// Optional error code.
  final String? code;

  @override
  String toString() => 'SecureKeyStorageException: $message';
}

/// Security configuration for key storage operations.
///
/// REFACTORED: Removed ChangeNotifier - uses pure state management.
class SecurityConfig {
  /// Creates a new [SecurityConfig].
  const SecurityConfig({
    this.requireHardwareBacked = true,
    this.allowFallbackSecurity = false,
  });

  /// Whether hardware-backed security is required.
  final bool requireHardwareBacked;

  /// Whether fallback to software security is allowed.
  final bool allowFallbackSecurity;

  /// Default high-security configuration
  static const SecurityConfig strict = SecurityConfig();

  /// Desktop-compatible configuration (allows software-only security)
  static const SecurityConfig desktop = SecurityConfig(
    requireHardwareBacked: false,
    allowFallbackSecurity: true,
  );

  /// Fallback configuration for older devices
  static const SecurityConfig compatible = SecurityConfig(
    requireHardwareBacked: false,
    allowFallbackSecurity: true,
  );
}

/// Secure key storage service with hardware-backed protection.
///
/// REFACTORED: Removed ChangeNotifier - uses pure state management.
class SecureKeyStorage {
  /// Creates a new [SecureKeyStorage].
  ///
  /// If [securityConfig] is not provided, platform-appropriate defaults
  /// will be used.
  SecureKeyStorage({
    SecurityConfig? securityConfig,
    PlatformSecureStorage? platformStorage,
  }) : _platformStorage = platformStorage ?? PlatformSecureStorage.instance {
    if (securityConfig != null) {
      _securityConfig = securityConfig;
    } else {
      // Use platform-appropriate default configuration
      _securityConfig = _getPlatformDefaultConfig();
    }
  }

  static const String _primaryKeyId = 'nostr_primary_key';
  // ignore: unused_field - Reserved for future metadata implementation.
  static const String _keyCreatedAtKey = 'key_created_at';
  // ignore: unused_field - Reserved for future metadata implementation.
  static const String _lastAccessKey = 'last_key_access';
  static const String _savedKeysPrefix = 'saved_identity_';

  final PlatformSecureStorage _platformStorage;
  SecurityConfig _securityConfig = SecurityConfig.strict;

  // Bunker client for web platform
  NsecBunkerClient? _bunkerClient;
  bool _usingBunker = false;

  // Secure in-memory cache (automatically wiped)
  SecureKeyContainer? _cachedKeyContainer;
  DateTime? _cacheTimestamp;
  static const Duration _cacheTimeout = Duration(
    minutes: 5,
  ); // Reduced from 15 minutes

  // Initialization state
  bool _isInitialized = false;
  String? _initializationError;

  /// Get platform-appropriate default security configuration
  SecurityConfig _getPlatformDefaultConfig() {
    if (kIsWeb) {
      // Web: Use browser storage persistence, no hardware backing
      return SecurityConfig.desktop;
    } else if (!kIsWeb &&
        (Platform.isMacOS || Platform.isWindows || Platform.isLinux)) {
      // Desktop: Use OS keychain/credential store, allow software fallback
      return SecurityConfig.desktop;
    } else {
      // Mobile (iOS/Android): Prefer hardware backing but allow fallback
      return SecurityConfig.desktop;
    }
  }

  /// Initialize the secure key storage service
  Future<void> initialize() async {
    if (_isInitialized && _initializationError == null) return;

    _log.fine('Initializing SecureKeyStorage');

    try {
      // Initialize platform-specific secure storage
      await _platformStorage.initialize();

      // Check if we can meet our security requirements
      if (_securityConfig.requireHardwareBacked &&
          !_platformStorage.supportsHardwareSecurity) {
        if (!_securityConfig.allowFallbackSecurity) {
          throw const SecureKeyStorageException(
            'Hardware-backed security required but not available',
            code: 'hardware_not_available',
          );
        } else {
          _log.warning(
            'Hardware security not available, using software fallback',
          );
        }
      }

      _isInitialized = true;
      _initializationError = null;

      _log
        ..info('SecureKeyStorage initialized')
        ..fine('📱 Security level: ${_getSecurityLevelDescription()}');
    } on Exception catch (e) {
      _initializationError = e.toString();
      _log.severe('Failed to initialize secure key storage: $e');
      rethrow;
    }
  }

  /// Check if user has stored keys.
  ///
  /// This compatibility probe may report `false` on platform read errors.
  /// Use [hasKeysStrict] when proven absence is required before account cleanup
  /// or generating a replacement identity.
  Future<bool> hasKeys() async {
    await _ensureInitialized();
    return _platformStorage.hasKey(_primaryKeyId);
  }

  /// Checks raw PRIMARY presence and refuses uncertain storage results.
  ///
  /// This bypasses the in-memory key cache and preserves unreadable records.
  /// A `false` result means every selected fallback and native store proved
  /// that no PRIMARY record remains. Storage failures propagate so callers
  /// cannot mistake unavailable keys for a proven empty account.
  Future<bool> hasKeysStrict() async {
    await _ensureInitialized();
    return _platformStorage.hasKeyStrict(_primaryKeyId);
  }

  /// Captures unchanged login storage without exposing or restoring keys.
  ///
  /// Set [requireOwnedKeysAbsent] only after owner-scoped deletion succeeded.
  /// Valid foreign PRIMARY records remain bound to their exact bytes. Retained
  /// records can stay opaque; capturing them never grants account authority.
  /// Implementations unable to provide native evidence may return `null`;
  /// this never proves absence or authorizes a repeated sign-out shortcut.
  /// Storage failures propagate and never mean a record was absent.
  Future<LoginRecordsSnapshot?> captureLoginRecordsStrict(
    String ownerPubkey, {
    required bool requireOwnedKeysAbsent,
    void Function()? ensureCurrent,
  }) async {
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(ownerPubkey)) {
      throw const SecureKeyStorageException(
        'A complete canonical owner public key is required',
        code: 'invalid_owner_pubkey',
      );
    }
    ensureCurrent?.call();
    await _ensureInitialized();
    ensureCurrent?.call();
    return _platformStorage.captureLoginRecordsStrict(
      primaryKeyId: _primaryKeyId,
      identityKeyId: '$_savedKeysPrefix${Nip19.encodePubKey(ownerPubkey)}',
      ownerPubkey: ownerPubkey,
      requireOwnedKeysAbsent: requireOwnedKeysAbsent,
      ensureCurrent: ensureCurrent,
    );
  }

  /// Forgets the cached container, without disposing it, if it is the exact
  /// [container] instance.
  ///
  /// The caller then owns disposing [container]. Call it before
  /// [deleteOwnedLoginStrict] to keep signing with [container] after the
  /// stored keys are gone. A different cached container stays cached, and
  /// [deleteOwnedLoginStrict] disposes it only when it belongs to the deleted
  /// owner.
  void detachCachedContainerIfIdentical(SecureKeyContainer? container) {
    if (container != null && identical(_cachedKeyContainer, container)) {
      _clearCache();
    }
  }

  /// Removes proven login key copies for one complete owner public key.
  ///
  /// Both PRIMARY and that owner's saved identity are checked in current and
  /// legacy storage before any deletion. Unknown ownership refuses removal;
  /// other accounts' records and caches remain intact. [ensureCurrent] must
  /// throw if the caller's account operation has been retired.
  Future<void> deleteOwnedLoginStrict(
    String ownerPubkey, {
    void Function()? ensureCurrent,
  }) async {
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(ownerPubkey)) {
      throw const SecureKeyStorageException(
        'A complete canonical owner public key is required',
        code: 'invalid_owner_pubkey',
      );
    }
    ensureCurrent?.call();
    await _ensureInitialized();
    ensureCurrent?.call();
    final npub = Nip19.encodePubKey(ownerPubkey);
    await _platformStorage.deleteOwnedLoginRecordsStrict(
      primaryKeyId: _primaryKeyId,
      identityKeyId: '$_savedKeysPrefix$npub',
      ownerPubkey: ownerPubkey,
      ensureCurrent: ensureCurrent,
    );
    ensureCurrent?.call();
    final cached = _cachedKeyContainer;
    if (cached != null &&
        (cached.isDisposed || cached.publicKeyHex == ownerPubkey)) {
      cached.dispose();
      _clearCache();
    }
  }

  /// Generate and store a new secure key pair.
  ///
  /// Backs up the active key first and throws what [backUpPrimaryKey] throws.
  Future<SecureKeyContainer> generateAndStoreKeys({
    PrimaryKeyPersistenceGuard? primaryWriteGuard,
  }) async {
    await _ensureInitialized();

    _log.fine('Generating new secure Nostr key pair');

    late SecureKeyContainer keyContainer;
    try {
      // Generation is in memory; the owner is known before the first write.
      keyContainer = await SecureKeyContainer.generate();
    } catch (e) {
      _log.severe('Key generation error: $e');
      if (e is SecureKeyStorageException) rethrow;
      throw SecureKeyStorageException('Failed to generate keys: $e');
    }

    try {
      _log.fine('📱 Generated key for: ${pubkeyForLogs(keyContainer.npub)}');
      var attempted = false;
      var persisted = false;
      var closed = false;
      Future<void>? launched;
      Future<void> persistNative() async {
        try {
          await backUpPrimaryKey();
          final result = await _platformStorage.storeKey(
            keyId: _primaryKeyId,
            keyContainer: keyContainer,
            requireHardwareBacked: _securityConfig.requireHardwareBacked,
          );
          if (!result.success) {
            throw SecureKeyStorageException(
              'Failed to store key: ${result.error}',
            );
          }
          _updateCache(keyContainer);
          await _storeMetadata();
          persisted = true;
          Log.debug(
            '🔒 Security level: ${result.securityLevel?.name ?? "unknown"}',
            name: 'SecureKeyStorage',
            category: LogCategory.auth,
          );
        } catch (e) {
          if (e is SecureKeyStorageException) rethrow;
          throw SecureKeyStorageException('Failed to generate keys: $e');
        }
      }

      Future<void> persist() {
        if (closed || attempted) {
          throw const SecureKeyStorageException(
            'Generated PRIMARY persistence is no longer available',
          );
        }
        attempted = true;
        final future = persistNative();
        launched = future;
        // An incorrect guard may launch without awaiting. Own that error
        // immediately, then drain the original future before any disposal.
        unawaited(
          future.then<void>((_) {}, onError: (Object _, StackTrace _) {}),
        );
        return future;
      }

      Object? failure;
      StackTrace? failureStack;
      try {
        if (primaryWriteGuard == null) {
          await persist();
        } else {
          await primaryWriteGuard(keyContainer.publicKeyHex, persist);
          if (launched != null && !persisted) {
            throw const SecureKeyStorageException(
              'Generated PRIMARY guard returned before persistence settled',
            );
          }
        }
      } on Object catch (error, stack) {
        failure = error;
        failureStack = stack;
      } finally {
        closed = true;
      }
      final pending = launched;
      if (pending != null) {
        try {
          await pending;
        } on Object catch (error, stack) {
          failure ??= error;
          failureStack ??= stack;
        }
      }
      if (failure != null) {
        Error.throwWithStackTrace(failure, failureStack!);
      }
      if (!persisted) {
        throw const SecureKeyStorageException(
          'Generated PRIMARY persistence was not completed',
        );
      }

      _log.info('Generated and stored new secure key pair');
      return keyContainer;
    } on Object {
      // This new object was never delivered to a caller. Preserve native bytes
      // for recovery, while preventing a disposed object from remaining cached.
      if (identical(_cachedKeyContainer, keyContainer)) {
        _clearCache();
      }
      keyContainer.dispose();
      // Guard failures retain their type so callers can preserve newer epochs.
      rethrow;
    }
  }

  /// Import keys from nsec (bech32 private key).
  ///
  /// Backs up the active key first and throws what [backUpPrimaryKey] throws.
  Future<SecureKeyContainer> importFromNsec(String nsec) async {
    await _ensureInitialized();

    _log.fine('Importing keys from nsec');

    try {
      if (!Nip19.isPrivateKey(nsec)) {
        throw const SecureKeyStorageException('Invalid nsec format');
      }

      // Create secure container from nsec
      final keyContainer = SecureKeyContainer.fromNsec(nsec);

      _log.fine('📱 Imported key for: ${pubkeyForLogs(keyContainer.npub)}');

      await backUpPrimaryKey(replacementPubkey: keyContainer.publicKeyHex);

      // Store in platform-specific secure storage
      final result = await _platformStorage.storeKey(
        keyId: _primaryKeyId,
        keyContainer: keyContainer,
        requireHardwareBacked: _securityConfig.requireHardwareBacked,
      );

      if (!result.success) {
        keyContainer.dispose();
        throw SecureKeyStorageException(
          'Failed to store imported key: ${result.error}',
        );
      }

      // Update cache
      _updateCache(keyContainer);

      // Store metadata
      await _storeMetadata();

      _log.info('Keys imported and stored securely');
      Log.debug(
        '🔒 Security level: ${result.securityLevel?.name ?? "unknown"}',
        name: 'SecureKeyStorage',
        category: LogCategory.auth,
      );

      return keyContainer;
    } catch (e) {
      _log.severe('Import error: $e');
      if (e is SecureKeyStorageException) rethrow;
      throw SecureKeyStorageException('Failed to import keys: $e');
    }
  }

  /// Get the current secure key container
  Future<SecureKeyContainer?> getKeyContainer() async {
    await _ensureInitialized();

    // Check cache first - if valid, always return the cached container
    if (_cachedKeyContainer != null && !_cachedKeyContainer!.isDisposed) {
      await _updateLastAccess();
      _log.info('Returning cached secure key container');
      return _cachedKeyContainer;
    }

    try {
      _log.fine('📱 Retrieving secure key container from storage');

      final keyContainer = await _platformStorage.retrieveKey(
        keyId: _primaryKeyId,
      );

      if (keyContainer == null) {
        _log.warning('No key found in secure storage');
        return null;
      }

      // Update cache - container kept alive until explicitly disposed
      _updateCache(keyContainer);

      await _updateLastAccess();

      _log.info('Retrieved and cached secure key container');
      return keyContainer;
    } on Object catch (e) {
      _log.severe('Error retrieving key container: $e');
      if (e is SecureKeyStorageException) rethrow;
      throw SecureKeyStorageException('Failed to retrieve keys: $e');
    }
  }

  /// Import keys from hex private key.
  ///
  /// Backs up the active key first and throws what [backUpPrimaryKey] throws.
  Future<SecureKeyContainer> importFromHex(String privateKeyHex) async {
    await _ensureInitialized();

    _log.fine('Importing keys from hex to secure storage');

    try {
      if (!keyIsValid(privateKeyHex)) {
        throw const SecureKeyStorageException('Invalid private key format');
      }

      // Create secure container from hex
      final keyContainer = SecureKeyContainer.fromPrivateKeyHex(privateKeyHex);

      _log.fine('📱 Imported key for: ${pubkeyForLogs(keyContainer.npub)}');

      await backUpPrimaryKey(replacementPubkey: keyContainer.publicKeyHex);

      // Store in platform-specific secure storage
      final result = await _platformStorage.storeKey(
        keyId: _primaryKeyId,
        keyContainer: keyContainer,
        requireHardwareBacked: _securityConfig.requireHardwareBacked,
      );

      if (!result.success) {
        keyContainer.dispose();
        throw SecureKeyStorageException(
          'Failed to store imported key: ${result.error}',
        );
      }

      // Update cache
      _updateCache(keyContainer);

      // Store metadata
      await _storeMetadata();

      _log.info('Keys imported from hex and stored securely');
      Log.debug(
        '🔒 Security level: ${result.securityLevel?.name ?? "unknown"}',
        name: 'SecureKeyStorage',
        category: LogCategory.auth,
      );

      return keyContainer;
    } catch (e) {
      _log.severe('Hex import error: $e');
      if (e is SecureKeyStorageException) rethrow;
      throw SecureKeyStorageException('Failed to import keys: $e');
    }
  }

  /// Get only the public key (npub)
  Future<String?> getPublicKey() async {
    final keyContainer = await getKeyContainer();
    return keyContainer?.npub;
  }

  /// Perform operation with private key (for signing)
  Future<T?> withPrivateKey<T>(
    T Function(String privateKeyHex) operation,
  ) async {
    final keyContainer = await getKeyContainer();
    if (keyContainer == null) return null;

    _log.fine('📱 Private key accessed for signing operation');
    await _updateLastAccess();

    return keyContainer.withPrivateKey(operation);
  }

  /// Export nsec for backup (use with extreme caution!)
  Future<String?> exportNsec() async {
    final keyContainer = await getKeyContainer();
    if (keyContainer == null) return null;

    _log.warning('NSEC export requested - ensure secure handling');

    return keyContainer.withNsec((nsec) => nsec);
  }

  /// Delete all stored keys (irreversible!)
  Future<void> deleteKeys() async {
    await _ensureInitialized();

    _log.fine('📱️ Deleting all stored secure keys');

    // Always clear in-memory state first — prevents the app from using the
    // key even if platform deletion fails below.
    _cachedKeyContainer?.dispose();
    _clearCache();

    // Now attempt platform-level deletion. If this fails the key may still
    // be in the Secure Enclave / Keychain, so we throw to let callers warn
    // the user.
    final success = await _platformStorage.deleteKey(keyId: _primaryKeyId);

    if (!success) {
      throw const SecureKeyStorageException(
        'Platform key deletion failed — key may still be on device',
        code: 'platform_deletion_failed',
      );
    }

    _log.info('All keys deleted');
  }

  /// Restores the PRIMARY key slot to [keyContainer].
  ///
  /// Account switching snapshots PRIMARY before probing the target account. If
  /// the probe fails after `switchToIdentity` has already committed, callers
  /// use this method to put cold-launch identity back where it was.
  ///
  /// The snapshot is usually the cached container itself — [getKeyContainer]
  /// returns the cache on a hit and caches what it retrieves on a miss — so the
  /// outgoing container is only disposed when it is a *different* object.
  /// Disposing it unconditionally killed the very container being restored, and
  /// `storeKey` then threw on the disposed private key.
  Future<void> restorePrimaryKeyContainer(
    SecureKeyContainer? keyContainer,
  ) async {
    await _ensureInitialized();

    if (!identical(_cachedKeyContainer, keyContainer)) {
      _cachedKeyContainer?.dispose();
    }
    _clearCache();

    if (keyContainer == null) {
      final success = await _platformStorage.deleteKey(keyId: _primaryKeyId);
      if (!success) {
        throw const SecureKeyStorageException(
          'Platform primary key deletion failed during restore',
          code: 'platform_deletion_failed',
        );
      }
      _log.info('Restored empty PRIMARY identity');
      return;
    }

    final result = await _platformStorage.storeKey(
      keyId: _primaryKeyId,
      keyContainer: keyContainer,
      requireHardwareBacked: _securityConfig.requireHardwareBacked,
    );

    if (!result.success) {
      throw SecureKeyStorageException(
        'Failed to restore PRIMARY identity: ${result.error}',
      );
    }

    _updateCache(keyContainer);
    _log.info('Restored PRIMARY identity: ${pubkeyForLogs(keyContainer.npub)}');
  }

  // =========================================================================
  // Backup Key Management
  // =========================================================================

  static const String _backupKeyId = 'nostr_backup_key';
  static const String _backupTimestampKey = 'backup_created_at';

  /// Check if backup key exists
  Future<bool> hasBackupKey() async {
    await _ensureInitialized();
    try {
      return await _platformStorage.hasKey(_backupKeyId);
    } on Exception catch (e) {
      _log.severe('Failed to check backup key: $e');
      return false;
    }
  }

  /// Store backup key
  Future<void> saveBackupKey(String privateKeyHex) async {
    await _ensureInitialized();

    _log.fine('📱 Saving backup key to secure storage');

    try {
      // Create secure container for backup key
      final backupContainer = SecureKeyContainer.fromPrivateKeyHex(
        privateKeyHex,
      );

      // Store backup key
      final result = await _platformStorage.storeKey(
        keyId: _backupKeyId,
        keyContainer: backupContainer,
        requireHardwareBacked: _securityConfig.requireHardwareBacked,
      );

      if (!result.success) {
        backupContainer.dispose();
        throw SecureKeyStorageException(
          'Failed to store backup key: ${result.error}',
        );
      }

      // Store backup timestamp in SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _backupTimestampKey,
        DateTime.now().toIso8601String(),
      );

      backupContainer.dispose();

      _log.info('Backup key stored successfully');
    } catch (e) {
      throw SecureKeyStorageException('Failed to save backup key: $e');
    }
  }

  /// Get backup key container
  Future<SecureKeyContainer?> getBackupKeyContainer() async {
    await _ensureInitialized();

    try {
      final keyContainer = await _platformStorage.retrieveKey(
        keyId: _backupKeyId,
      );

      if (keyContainer == null) {
        _log.fine('No backup key found in storage');
        return null;
      }

      _log.fine('Retrieved backup key from secure storage');
      return keyContainer;
    } on Exception catch (e) {
      _log.severe('Failed to retrieve backup key: $e');
      return null;
    }
  }

  /// Delete backup key
  Future<void> deleteBackupKey() async {
    await _ensureInitialized();

    _log.fine('📱 Deleting backup key');

    // Clear backup timestamp first (unconditionally).
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_backupTimestampKey);

    final success = await _platformStorage.deleteKey(keyId: _backupKeyId);

    if (!success) {
      throw const SecureKeyStorageException(
        'Platform backup key deletion failed — key may still be on device',
        code: 'platform_deletion_failed',
      );
    }

    _log.info('Backup key deleted');
  }

  /// Store a key container for a specific identity (multi-account support)
  ///
  /// Throws [SecureKeyStorageException] with code `npub_pubkey_mismatch`
  /// when [keyContainer]'s self-derived npub does not equal [npub]. The
  /// container is filed under [npub]; a mismatch would let readers retrieve
  /// keys for a different account than they asked for. Caller discipline
  /// alone previously guarded this invariant.
  Future<void> storeIdentityKeyContainer(
    String npub,
    SecureKeyContainer keyContainer,
  ) async {
    await _ensureInitialized();

    if (keyContainer.npub != npub) {
      _log.severe(
        'Rejected storeIdentityKeyContainer: container npub does not '
        'match filing npub (code=npub_pubkey_mismatch)',
      );
      throw const SecureKeyStorageException(
        'Identity key mismatch: container pubkey does not derive to '
        'provided npub',
        code: 'npub_pubkey_mismatch',
      );
    }

    try {
      _log.fine('📱 Storing identity key container for ${pubkeyForLogs(npub)}');

      final identityKeyId = '$_savedKeysPrefix$npub';

      final result = await _platformStorage.storeKey(
        keyId: identityKeyId,
        keyContainer: keyContainer,
        requireHardwareBacked: _securityConfig.requireHardwareBacked,
      );

      if (!result.success) {
        throw SecureKeyStorageException(
          'Failed to store identity: ${result.error}',
        );
      }

      _log.info('Stored identity for ${pubkeyForLogs(npub)}');
    } catch (e) {
      if (e is SecureKeyStorageException) rethrow;
      throw SecureKeyStorageException('Failed to store identity: $e');
    }
  }

  /// Retrieve a key container for a specific identity
  Future<SecureKeyContainer?> getIdentityKeyContainer(String npub) async {
    await _ensureInitialized();

    try {
      final identityKeyId = '$_savedKeysPrefix$npub';

      return await _platformStorage.retrieveKey(keyId: identityKeyId);
    } on Exception catch (e) {
      _log.severe('Error retrieving identity: $e');
      return null;
    }
  }

  /// Makes sure replacing the active key cannot destroy its only copy.
  ///
  /// Saves the key in its account's identity slot, unless that slot already
  /// holds it, and reads the copy back. Does nothing when no key is active or
  /// [replacementPubkey], the full hex public key about to be stored, is the
  /// active account. It also lets an unreadable key be replaced, because
  /// refusing would keep its owner from importing a working one.
  ///
  /// Throws [SecureKeyStorageException] with code `primary_backup_failed` when
  /// the copy cannot be confirmed. The active key is then still in place.
  Future<void> backUpPrimaryKey({String? replacementPubkey}) async {
    final SecureKeyContainer? active;
    try {
      active = await getKeyContainer();
    } on SecureKeyStorageException catch (e) {
      Log.warning(
        'Active key is unreadable, so it cannot be backed up: $e',
        name: 'SecureKeyStorage',
        category: LogCategory.auth,
      );
      return;
    }
    if (active == null || active.publicKeyHex == replacementPubkey) return;

    final npub = active.npub;
    if (await _hasSavedKey(npub)) return;
    try {
      await storeIdentityKeyContainer(npub, active);
    } on SecureKeyStorageException catch (e) {
      throw SecureKeyStorageException(
        // The platform error can echo the key it was asked to store.
        active.withPrivateKey(
          (privateKeyHex) => 'Could not back up the active key: ${e.message}'
              .replaceAll(privateKeyHex, '[redacted]'),
        ),
        code: 'primary_backup_failed',
      );
    }
    if (!await _hasSavedKey(npub)) {
      throw const SecureKeyStorageException(
        'Could not back up the active key: its saved copy does not read back',
        code: 'primary_backup_failed',
      );
    }
  }

  Future<bool> _hasSavedKey(String npub) async {
    final saved = await getIdentityKeyContainer(npub);
    final matches = saved?.npub == npub;
    saved?.dispose();
    return matches;
  }

  /// Delete a key container archived for a specific identity.
  ///
  /// This does not delete the PRIMARY key slot. Account-removal callers must
  /// independently verify that PRIMARY belongs to the identity being removed
  /// before deleting it, because external-signer sessions can be active while
  /// PRIMARY still belongs to a different local account.
  Future<void> deleteIdentityKeyContainer(String npub) async {
    await _ensureInitialized();

    final identityKeyId = '$_savedKeysPrefix$npub';
    _log.fine('📱️ Deleting identity key container for ${pubkeyForLogs(npub)}');

    final success = await _platformStorage.deleteKey(keyId: identityKeyId);

    if (!success) {
      throw const SecureKeyStorageException(
        'Platform identity key deletion failed — key may still be on device',
        code: 'platform_deletion_failed',
      );
    }

    _log.info('Deleted identity for ${pubkeyForLogs(npub)}');
  }

  /// Switch to a different identity.
  ///
  /// Backs up the active key first. Returns false and leaves that key in place
  /// when it cannot be backed up or read, or when [npub] has no saved key.
  Future<bool> switchToIdentity(String npub) async {
    try {
      // Throws on an unreadable key, which backUpPrimaryKey would let go.
      await getKeyContainer();
      await backUpPrimaryKey();

      // Get target identity
      final targetContainer = await getIdentityKeyContainer(npub);
      if (targetContainer == null) {
        _log.severe('Target identity not found');
        return false;
      }

      // Store as primary identity
      final result = await _platformStorage.storeKey(
        keyId: _primaryKeyId,
        keyContainer: targetContainer,
        requireHardwareBacked: _securityConfig.requireHardwareBacked,
      );

      if (!result.success) {
        targetContainer.dispose();
        return false;
      }

      // Update cache
      _updateCache(targetContainer);

      _log.info('Switched to identity: ${pubkeyForLogs(npub)}');

      return true;
    } on Exception catch (e) {
      _log.severe('Error switching identity: $e');
      return false;
    }
  }

  /// Get security information
  Map<String, dynamic> get securityInfo => {
    'platform': _platformStorage.platformName,
    'hardware_backed': _platformStorage.supportsHardwareSecurity,
    'capabilities': _platformStorage.capabilities.map((c) => c.name).toList(),
    'security_config': {
      'require_hardware': _securityConfig.requireHardwareBacked,
      'allow_fallback': _securityConfig.allowFallbackSecurity,
    },
    'cache_timeout_minutes': _cacheTimeout.inMinutes,
  };

  /// Update the in-memory cache with a new key container
  void _updateCache(SecureKeyContainer keyContainer) {
    // Don't dispose old cached container immediately - let it be garbage
    // collected to avoid disposing containers still in use by calling code
    _cachedKeyContainer = keyContainer;
    _cacheTimestamp = DateTime.now();
  }

  /// Clear the in-memory cache (without disposing - only clear reference)
  void _clearCache() {
    _cachedKeyContainer = null;
    _cacheTimestamp = null;
    _log.fine('🧹 Secure key cache cleared (reference only)');
  }

  /// Public method to clear cache (for compatibility)
  void clearCache() {
    _clearCache();
  }

  /// Check if the cache is still valid
  // ignore: unused_element
  bool _isCacheValid() {
    if (_cacheTimestamp == null) return false;

    final age = DateTime.now().difference(_cacheTimestamp!);
    return age < _cacheTimeout;
  }

  /// Store metadata about key operations
  Future<void> _storeMetadata() async {
    // TODO(secure-storage): Implement metadata storage.
    // (creation time, last access, etc.)
    // This needs regular SharedPreferences for non-sensitive metadata
  }

  /// Update the last access timestamp
  Future<void> _updateLastAccess() async {
    // TODO(secure-storage): Implement last access tracking.
  }

  /// Get security level description
  String _getSecurityLevelDescription() {
    final parts = <String>[];

    if (_usingBunker) {
      parts.add('Bunker (Remote signing)');
    } else if (_platformStorage.supportsHardwareSecurity) {
      parts.add('Hardware-backed');
    } else {
      parts.add('Software-only');
    }

    return parts.join(', ');
  }

  /// Ensure the service is initialized
  Future<void> _ensureInitialized() async {
    if (!_isInitialized || _initializationError != null) {
      await initialize();
    }
  }

  /// Disposes of the service and cleans up resources.
  void dispose() {
    _log.fine('📱️ Disposing SecureKeyStorage');
    // Dispose cached container when service is disposed (app shutdown)
    _cachedKeyContainer?.dispose();
    _clearCache();
    disconnectBunker();
  }

  /// Authenticate with nsec bunker for web platform
  Future<bool> authenticateWithBunker({
    required String username,
    required String password,
    required String bunkerEndpoint,
  }) async {
    if (!kIsWeb) {
      _log.warning('Bunker authentication is only for web platform');
      return false;
    }

    try {
      _log.fine('Authenticating with nsec bunker');

      _bunkerClient = NsecBunkerClient(authEndpoint: bunkerEndpoint);

      final authResult = await _bunkerClient!.authenticate(
        username: username,
        password: password,
      );

      if (!authResult.success) {
        _log.severe('Bunker authentication failed: ${authResult.error}');
        _bunkerClient = null;
        return false;
      }

      // Connect to the bunker relay
      final connected = await _bunkerClient!.connect();
      if (!connected) {
        _log.severe('Failed to connect to bunker relay');
        _bunkerClient = null;
        return false;
      }

      _usingBunker = true;
      _isInitialized = true;

      // Get public key from bunker and create a pseudo-container
      final pubkey = await _bunkerClient!.getPublicKey();
      if (pubkey != null) {
        // Create a special container for bunker-based keys
        // This won't have the private key but will have the public key
        final bunkerContainer = _createBunkerKeyContainer(pubkey);

        if (bunkerContainer == null) {
          // Feature not yet implemented - return false to indicate failure
          _log.severe(
            'Cannot create bunker key container - feature not yet implemented',
          );
          _bunkerClient = null;
          _usingBunker = false;
          return false;
        }

        _cachedKeyContainer = bunkerContainer;
        _cacheTimestamp = DateTime.now();
      }

      _log.info('Successfully authenticated with nsec bunker');

      return true;
    } on Exception catch (e) {
      _log.severe('Bunker authentication error: $e');
      _bunkerClient = null;
      _usingBunker = false;
      return false;
    }
  }

  /// Create a special key container for bunker-based keys
  SecureKeyContainer? _createBunkerKeyContainer(String publicKey) {
    // For bunker, we create a container with only the public key
    // The private key remains on the bunker server
    // This is a special case where signing happens remotely

    // Note: This requires updating SecureKeyContainer to support
    // public-key-only mode for bunker scenarios
    // For now, return null to indicate feature is not yet implemented

    _log.warning(
      'NIP-46 bunker key container feature is not yet implemented. '
      'Bunker auth will not work until this feature is completed.',
    );

    // Return null instead of throwing to prevent app crashes
    return null;
  }

  /// Sign an event using bunker (for web platform)
  Future<Map<String, dynamic>?> signEventWithBunker(
    Map<String, dynamic> event,
  ) async {
    if (!_usingBunker || _bunkerClient == null) {
      _log.severe('Bunker not available for signing');
      return null;
    }

    try {
      return await _bunkerClient!.signEvent(event);
    } on Exception catch (e) {
      _log.severe('Bunker signing error: $e');
      return null;
    }
  }

  /// Check if using bunker for key management
  bool get isUsingBunker => _usingBunker;

  /// Disconnect from bunker
  void disconnectBunker() {
    if (_bunkerClient != null) {
      _bunkerClient!.disconnect();
      _bunkerClient = null;
      _usingBunker = false;
      _clearCache();
    }
  }
}
