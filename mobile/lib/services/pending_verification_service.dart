// ABOUTME: Service to persist pending email verification data across app restarts
// ABOUTME: Enables auto-login when app is cold-started via email verification deep link

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:openvine/services/file_storage_transaction.dart';
import 'package:openvine/services/windows_secure_storage.dart';
import 'package:openvine/utils/sensitive_uri_for_logs.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:uuid/uuid.dart';

/// Data class representing pending email verification credentials
class PendingVerification {
  const PendingVerification({
    required this.deviceCode,
    required this.verifier,
    required this.email,
    required this.createdAt,
    this.ownerPublicKeyHex,
    String? attemptId,
  }) : _storageRecordKey = attemptId;

  const PendingVerification._stored({
    required this.deviceCode,
    required this.verifier,
    required this.email,
    required this.createdAt,
    required String storageRecordKey,
    this.ownerPublicKeyHex,
  }) : _storageRecordKey = storageRecordKey;

  final String deviceCode;
  final String verifier;
  final String email;
  final DateTime createdAt;
  final String? ownerPublicKeyHex;
  final String? _storageRecordKey;

  /// Opaque, non-secret identity of the stored attempt. Unlike its email or
  /// credentials, this may travel in a verification route.
  String? get attemptId => _storageRecordKey;

  /// Expiration duration for pending verification data (24 hours).
  ///
  /// Matches keycast's 24h email-verify window (keycast#262). The deviceCode +
  /// verifier must survive that long so a user who returns late — e.g. after
  /// reading the PIN from their email hours later — still has the verifier to
  /// exchange the synchronously-returned OAuth code.
  static const expirationDuration = Duration(hours: 24);

  /// Check if this pending verification has expired
  bool get isExpired =>
      DateTime.now().difference(createdAt) > expirationDuration;
}

/// Serializes the device-wide pending-verification keyspace across containers.
/// An uncertain publication fences the keyspace for this process; replacing an
/// account container must not replace this queue.
class PendingVerificationStorageQueue {
  PendingVerificationStorageQueue({StorageTransaction? transaction})
    : _transaction = transaction ?? WindowsSecureStorage.transaction;

  final StorageTransaction? _transaction;
  Future<void> _tail = Future<void>.value();
  bool _publicationUncertain = false;

  void _ensurePublicationCertain() {
    if (_publicationUncertain) {
      throw StateError('Pending verification publication requires restart');
    }
  }

  Future<T> run<T>(Future<T> Function() operation) async {
    final previous = _tail;
    final finished = Completer<void>();
    _tail = finished.future;
    await previous;
    try {
      return await (_transaction?.run(operation) ?? operation());
    } finally {
      finished.complete();
    }
  }
}

/// Service to persist and retrieve pending email verification data.
///
/// When a user registers and needs to verify their email, we persist the
/// deviceCode and verifier so that if the app is cold-started via the
/// verification deep link, we can complete the OAuth flow automatically
/// instead of requiring the user to log in manually.
class PendingVerificationService {
  PendingVerificationService(
    this._storage,
    this._preferences, {
    required PendingVerificationStorageQueue storageQueue,
    String Function()? newRecordKey,
    bool? useSecurePublication,
    DateTime Function()? now,
  }) : _storageQueue = storageQueue,
       _useSecurePublication =
           useSecurePublication ?? WindowsSecureStorage.transaction != null,
       _newRecordKey =
           newRecordKey ?? (() => '$_recordPrefix${const Uuid().v4()}'),
       _now = now ?? DateTime.now;

  final FlutterSecureStorage _storage;
  final SharedPreferences _preferences;
  final PendingVerificationStorageQueue _storageQueue;
  final String Function() _newRecordKey;
  final bool _useSecurePublication;
  final DateTime Function() _now;

  // A negative hint belongs to exactly one immutable attempt. A later save
  // publishes a new slot, so it cannot be hidden by delayed cleanup.
  static const _emptySlotKey = 'pending_verification_empty_slot';
  static const _legacyEmptySincePrefix = 'legacy_empty_since:';
  static const _committedSlotKey = 'pending_verification_committed_slot';
  static const _retiredInviteRemovedKey =
      'pending_verification_retired_invite_removed';
  // Device-wide verification survives account-container replacement.
  static const List<String> deviceScopedPrefsKeys = [
    _committedSlotKey,
    _emptySlotKey,
    _retiredInviteRemovedKey,
  ];
  static const _recordPrefix = 'pending_verification_record_';
  static const _legacyRecordKey = 'legacy';

  static const _keyDeviceCode = 'pending_verification_device_code';
  static const _keyVerifier = 'pending_verification_verifier';
  static const _keyEmail = 'pending_verification_email';
  static const _keyCreatedAt = 'pending_verification_created_at';
  // TODO(#9116): Remove after the supported upgrade window no longer includes
  // releases that persisted invite codes with pending verification data.
  static const _retiredInviteCodeKey = 'pending_verification_invite_code';
  static const _keyOwnerPublicKeyHex =
      'pending_verification_owner_public_key_hex';

  /// Save pending verification data to secure storage.
  ///
  /// Call this after successful registration when email verification is required.
  /// Writes an immutable attempt-specific record, leaving committed records
  /// untouched even across independent web tabs with separate device queues.
  /// Windows publishes in the secure map under the complete operation's file
  /// lease; other platforms publish through preferences after the native write
  /// and final activation check.
  /// Later retirement does not revoke a completed publication: the record must
  /// still survive a restart. Callers recheck activation before navigating.
  Future<PendingVerification?> save({
    required String deviceCode,
    required String verifier,
    required String email,
    String? ownerPublicKeyHex,
    bool Function()? isCurrentActivation,
  }) => _storageQueue.run(() async {
    try {
      _storageQueue._ensurePublicationCertain();
      // Refresh the pointer before choosing a slot. Read failure stops this
      // save before either slot can change. Reload alone cannot reconcile a
      // failed publication: the device queue fences that case until restart.
      final previousSlot = await _readCommittedSlot();
      if (isCurrentActivation?.call() == false) return null;
      final createdAt = DateTime.now().toIso8601String();
      final slot = _newRecordKey();
      await _storage.write(
        key: slot,
        value: jsonEncode({
          'deviceCode': deviceCode,
          'verifier': verifier,
          'email': email,
          'createdAt': createdAt,
          'ownerPublicKeyHex': ownerPublicKeyHex,
        }),
      );
      if (isCurrentActivation?.call() == false) {
        await _removeRecord(slot);
        return null;
      }
      // Only a non-secret slot name is published. The complete
      // credential tuple is already durable before this commit point.
      await _publishSlot(slot);
      await _removeRecord(previousSlot);
      // Retire the old credential tuple only after the new save commits,
      // including upgrades after an earlier save left it unreachable.
      await _removeLegacyRecord();
      await _removeRetiredInvite();
      Log.info(
        'Saved pending verification for ${redactEmailForLogs(email)}',
        name: 'PendingVerificationService',
        category: LogCategory.auth,
      );
      return PendingVerification._stored(
        deviceCode: deviceCode,
        verifier: verifier,
        email: email,
        createdAt: DateTime.parse(createdAt),
        ownerPublicKeyHex: ownerPublicKeyHex,
        storageRecordKey: slot,
      );
    } catch (e) {
      Log.error(
        'Failed to save pending verification: $e',
        name: 'PendingVerificationService',
        category: LogCategory.auth,
      );
      rethrow;
    }
  });

  /// Load pending verification data from secure storage.
  ///
  /// Returns null if no pending verification exists, data is incomplete,
  /// or data has expired (after the 24h verify window).
  Future<PendingVerification?> load() => _load();

  /// Loads the attempt selected by the originating save or startup read.
  /// A superseding pointer retires it; it never selects that successor.
  Future<PendingVerification?> loadAttempt(String attemptId) =>
      _load(attemptId: attemptId);

  Future<PendingVerification?> _load({
    String? attemptId,
  }) async {
    try {
      return await _storageQueue.run(() async {
        _storageQueue._ensurePublicationCertain();
        // The queue check above rejects failed publication, even on backends
        // whose reload returns their own optimistic cache.
        final slot = await _readCommittedSlot();
        await _removeRetiredInvite();
        if (attemptId != null &&
            slot != (attemptId == _legacyRecordKey ? null : attemptId)) {
          // Supersession retires the old identity even when
          // best-effort deletion left its payload behind. Never adopt its successor.
          return null;
        }
        if (slot != null && !slot.startsWith(_recordPrefix)) return null;
        final current = slot ?? _legacyRecordKey;
        if (_isRememberedEmpty(current)) {
          return null;
        }
        final List<String?> results;
        if (slot == null) {
          // Existing installs retain their original record until a new one
          // commits or the originating screen consumes it.
          results = await Future.wait([
            _storage.read(key: _keyDeviceCode),
            _storage.read(key: _keyVerifier),
            _storage.read(key: _keyEmail),
            _storage.read(key: _keyCreatedAt),
            _storage.read(key: _keyOwnerPublicKeyHex),
          ]);
          if (results.every((value) => value == null)) {
            await _rememberLegacyEmptyObserved();
            return null;
          }
        } else {
          final raw = await _storage.read(key: slot);
          if (raw == null) return null;
          final record = jsonDecode(raw) as Map<String, dynamic>;
          results = [
            record['deviceCode'] as String?,
            record['verifier'] as String?,
            record['email'] as String?,
            record['createdAt'] as String?,
            record['ownerPublicKeyHex'] as String?,
          ];
        }

        final deviceCode = results[0];
        final verifier = results[1];
        final email = results[2];
        final createdAtStr = results[3];
        final ownerPublicKeyHex = results[4];

        // All fields required
        if (deviceCode == null || verifier == null || email == null) {
          return null;
        }

        // Parse createdAt, default to epoch if missing (legacy data)
        final createdAt = createdAtStr != null
            ? DateTime.tryParse(createdAtStr) ??
                  DateTime.fromMillisecondsSinceEpoch(0)
            : DateTime.fromMillisecondsSinceEpoch(0);

        final pending = PendingVerification._stored(
          deviceCode: deviceCode,
          verifier: verifier,
          email: email,
          createdAt: createdAt,
          ownerPublicKeyHex: ownerPublicKeyHex,
          storageRecordKey: slot ?? _legacyRecordKey,
        );

        // Check expiration
        if (pending.isExpired) {
          Log.info(
            'Pending verification for ${redactEmailForLogs(email)} has expired, '
            'clearing',
            name: 'PendingVerificationService',
            category: LogCategory.auth,
          );
          // This read may have captured an older record before another tab
          // published its own. Remove only the expired payload, never mutate
          // the shared pointer or clear whichever record it names now.
          if (slot == null) {
            await _deleteLegacyData();
            await _rememberEmpty(current);
          } else if (await _removeRecord(slot)) {
            await _rememberEmpty(current);
          }
          return null;
        }

        Log.info(
          'Loaded pending verification for ${redactEmailForLogs(email)}',
          name: 'PendingVerificationService',
          category: LogCategory.auth,
        );

        return pending;
      });
    } catch (e) {
      Log.error(
        'Failed to load pending verification (${e.runtimeType})',
        name: 'PendingVerificationService',
        category: LogCategory.auth,
      );
      return null;
    }
  }

  /// Removes only the verification this caller loaded, without changing the
  /// shared publication pointer. Another tab may publish while deletion is
  /// suspended, so comparing and then clearing that pointer is not safe.
  /// Tombstoning and deletion are independent best-effort operations. If both
  /// fail, the warning reports that the record may remain resumable.
  Future<void> clearAttempt(PendingVerification attempt) async {
    try {
      await _storageQueue.run(() async {
        _storageQueue._ensurePublicationCertain();
        final key = attempt._storageRecordKey;
        if (key == null ||
            (key != _legacyRecordKey && !key.startsWith(_recordPrefix))) {
          return;
        }
        final legacy = key == _legacyRecordKey;
        var tombstoned = false;
        try {
          // A successful tombstone keeps the attempt unreadable even when
          // subsequent deletion fails. New saves never reuse these keys.
          await _storage.write(
            key: legacy ? _keyCreatedAt : key,
            value: legacy
                ? DateTime.fromMillisecondsSinceEpoch(0).toIso8601String()
                : '{}',
          );
          tombstoned = true;
        } catch (e) {
          Log.warning(
            'Failed to mark verification consumed; attempting deletion '
            '(${e.runtimeType})',
            name: 'PendingVerificationService',
            category: LogCategory.auth,
          );
        }
        try {
          // A write refusal must not prevent independently available deletion.
          if (legacy) {
            await _deleteLegacyData();
          } else {
            await _storage.delete(key: key);
          }
          await _rememberEmpty(key);
        } catch (e) {
          Log.warning(
            tombstoned
                ? 'Failed to delete consumed verification (${e.runtimeType})'
                : 'Verification write and deletion both failed; the attempt '
                      'may remain resumable (${e.runtimeType})',
            name: 'PendingVerificationService',
            category: LogCategory.auth,
          );
        }
      });
    } catch (e) {
      Log.warning(
        'Failed to clear verification attempt (${e.runtimeType})',
        name: 'PendingVerificationService',
        category: LogCategory.auth,
      );
    }
  }

  // Locked Keychain items can appear absent on iOS. On Android,
  // flutter_secure_storage 9.2.4 with encryptedSharedPreferences can also
  // silently fall back to non-encrypted preferences on a transient Keystore
  // init failure, making legacy reads return null without throwing. Only
  // optimize Android, and hold an all-null legacy observation for the 24h
  // verification window before skipping future reads.
  bool get _canRememberEmpty =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      !_useSecurePublication;

  bool _isRememberedEmpty(String current) {
    if (!_canRememberEmpty) return false;
    final hint = _preferences.get(_emptySlotKey);
    if (hint == current) return true;
    if (current != _legacyRecordKey || hint is! String) return false;
    if (!hint.startsWith(_legacyEmptySincePrefix)) return false;
    final ms = int.tryParse(hint.substring(_legacyEmptySincePrefix.length));
    if (ms == null) return false;
    final firstObserved = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    return _now().toUtc().difference(firstObserved) >
        PendingVerification.expirationDuration;
  }

  Future<void> _rememberLegacyEmptyObserved() async {
    if (!_canRememberEmpty) return;
    // Preserve the earliest observation so repeat empty opens do not push the
    // 24h confirmation deadline forward.
    final existing = _preferences.get(_emptySlotKey);
    if (existing == _legacyRecordKey) return;
    if (existing is String && existing.startsWith(_legacyEmptySincePrefix)) {
      final ms = int.tryParse(
        existing.substring(_legacyEmptySincePrefix.length),
      );
      if (ms != null) return;
    }
    try {
      final nowMs = _now().toUtc().millisecondsSinceEpoch;
      await _preferences.setString(
        _emptySlotKey,
        '$_legacyEmptySincePrefix$nowMs',
      );
    } catch (e) {
      Log.warning(
        'Could not cache empty verification slot (${e.runtimeType})',
        name: 'PendingVerificationService',
        category: LogCategory.auth,
      );
    }
  }

  Future<void> _rememberEmpty(String slot) async {
    if (!_canRememberEmpty) return;
    try {
      await _preferences.setString(_emptySlotKey, slot);
    } catch (e) {
      Log.warning(
        'Could not cache empty verification slot (${e.runtimeType})',
        name: 'PendingVerificationService',
        category: LogCategory.auth,
      );
    }
  }

  Future<String?> _readCommittedSlot() async {
    if (_useSecurePublication) {
      final slot = await _storage.read(key: _committedSlotKey);
      if (slot != null) return slot;
    }
    await _preferences.reload();
    final legacySlot = _preferences.getString(_committedSlotKey);
    if (_useSecurePublication && legacySlot != null) {
      // Adopt only the published legacy slot, never a staged/orphan record.
      // Once persisted, later writes from a cached preferences map cannot
      // change the authoritative slot, including after a process restart.
      await _publishSlot(legacySlot);
    }
    return legacySlot;
  }

  Future<void> _publishSlot(String slot) async {
    try {
      if (_useSecurePublication) {
        await _storage.write(key: _committedSlotKey, value: slot);
      } else if (!await _preferences.setString(_committedSlotKey, slot)) {
        throw StateError('Pending verification publication failed');
      }
    } catch (_) {
      // Some platform backends also cache failed writes, so reload cannot
      // prove which slot a restarted process will select. Do not retire either
      // secure record; stop all readers/writers in this device scope.
      // A new process reconstructs the pointer from its persisted backend.
      _storageQueue._publicationUncertain = true;
      rethrow;
    }
  }

  Future<bool> _removeRecord(String? key) async {
    if (key == null || !key.startsWith(_recordPrefix)) return false;
    try {
      await _storage.delete(key: key);
      return true;
    } catch (e) {
      // Publication never relies on deletion. Failed cleanup can retain an
      // encrypted orphan, but cannot expose it through the committed pointer.
      Log.warning(
        'Failed to remove superseded verification (${e.runtimeType})',
        name: 'PendingVerificationService',
        category: LogCategory.auth,
      );
      return false;
    }
  }

  /// Nothing writes the retired invite code any more, so one successful
  /// delete per device is enough. Each skipped delete saves a secure storage
  /// call, which costs tens of milliseconds on Android (#11991).
  Future<void> _removeRetiredInvite() async {
    if (_preferences.getBool(_retiredInviteRemovedKey) ?? false) return;
    try {
      await _storage.delete(key: _retiredInviteCodeKey);
      await _preferences.setBool(_retiredInviteRemovedKey, true);
    } catch (e) {
      Log.warning(
        'Failed to remove retired pending-verification invite data: $e',
        name: 'PendingVerificationService',
        category: LogCategory.auth,
      );
    }
  }

  Future<void> _removeLegacyRecord() async {
    try {
      await _deleteLegacyData();
    } catch (e) {
      Log.warning(
        'Failed to remove superseded verification (${e.runtimeType})',
        name: 'PendingVerificationService',
        category: LogCategory.auth,
      );
    }
  }

  Future<void> _deleteLegacyData() async {
    await Future.wait([
      _storage.delete(key: _keyDeviceCode),
      _storage.delete(key: _keyVerifier),
      _storage.delete(key: _keyEmail),
      _storage.delete(key: _keyCreatedAt),
      _storage.delete(key: _retiredInviteCodeKey),
      _storage.delete(key: _keyOwnerPublicKeyHex),
    ]);
  }

  /// Whether a complete, committed and unexpired verification can be restored.
  Future<bool> hasPending() async => await load() != null;
}
