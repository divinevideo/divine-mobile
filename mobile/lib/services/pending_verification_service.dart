// ABOUTME: Service to persist pending email verification data across app restarts
// ABOUTME: Enables auto-login when app is cold-started via email verification deep link

import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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
      return await operation();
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
  }) : _storageQueue = storageQueue,
       _newRecordKey =
           newRecordKey ?? (() => '$_recordPrefix${const Uuid().v4()}');

  final FlutterSecureStorage _storage;
  final SharedPreferences _preferences;
  final PendingVerificationStorageQueue _storageQueue;
  final String Function() _newRecordKey;

  static const _committedSlotKey = 'pending_verification_committed_slot';
  // Device-wide verification survives account-container replacement.
  static const List<String> deviceScopedPrefsKeys = [_committedSlotKey];
  static const _slotA = 'pending_verification_record_a';
  static const _slotB = 'pending_verification_record_b';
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
  /// Publication is the synchronous preferences-cache update after the native
  /// write and the final activation check, with no suspension between them.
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
      await _preferences.reload();
      if (isCurrentActivation?.call() == false) return null;
      final createdAt = DateTime.now().toIso8601String();
      final previousSlot = _preferences.getString(_committedSlotKey);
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
      // Only a non-secret slot name goes into preferences. The complete
      // credential tuple is already durable before this commit point.
      await _publishSlot(slot);
      await _removeRecord(previousSlot);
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
  }) => _storageQueue.run(() async {
    try {
      _storageQueue._ensurePublicationCertain();
      // The queue check above rejects failed publication, even on backends
      // whose reload returns their own optimistic cache.
      await _preferences.reload();
      await _removeRetiredInvite();
      final slot = _preferences.getString(_committedSlotKey);
      if (attemptId != null &&
          slot != (attemptId == _legacyRecordKey ? null : attemptId)) {
        // Supersession/global erasure retires the old identity even when
        // best-effort deletion left its payload behind. Never adopt its successor.
        return null;
      }
      if (slot != null && !slot.startsWith(_recordPrefix)) return null;
      final List<String?> results;
      if (slot == null) {
        // Existing installs retain their original record until a new one
        // commits or clear publishes the explicit empty marker.
        results = await Future.wait([
          _storage.read(key: _keyDeviceCode),
          _storage.read(key: _keyVerifier),
          _storage.read(key: _keyEmail),
          _storage.read(key: _keyCreatedAt),
          _storage.read(key: _keyOwnerPublicKeyHex),
        ]);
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
        } else {
          await _removeRecord(slot);
        }
        return null;
      }

      Log.info(
        'Loaded pending verification for ${redactEmailForLogs(email)}',
        name: 'PendingVerificationService',
        category: LogCategory.auth,
      );

      return pending;
    } catch (e) {
      Log.error(
        'Failed to load pending verification (${e.runtimeType})',
        name: 'PendingVerificationService',
        category: LogCategory.auth,
      );
      return null;
    }
  });

  /// Clear pending verification data from secure storage.
  ///
  /// Explicitly clears the device's current pending verification, regardless
  /// of which attempt initiated the call. Screen completion and cancellation
  /// use [clearAttempt] instead so a newer tab's registration survives.
  Future<void> clear() => _storageQueue.run(_clearNow);

  /// Removes only the verification this caller loaded, without changing the
  /// shared publication pointer. Another tab may publish while deletion is
  /// suspended, so comparing and then clearing that pointer is not safe.
  /// Tombstoning and deletion are independent best-effort operations. If both
  /// fail, the warning reports that the record may remain resumable.
  Future<void> clearAttempt(PendingVerification attempt) => _storageQueue.run(
    () async {
      try {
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
      } catch (e) {
        Log.warning(
          'Failed to clear verification attempt (${e.runtimeType})',
          name: 'PendingVerificationService',
          category: LogCategory.auth,
        );
      }
    },
  );

  Future<void> _publishSlot(String slot) async {
    try {
      if (!await _preferences.setString(_committedSlotKey, slot)) {
        throw StateError('Pending verification publication failed');
      }
    } catch (_) {
      // Some platform backends also cache failed writes, so reload cannot
      // prove which slot a restarted process will select. Keep BOTH secure
      // records unchanged and stop all readers/writers in this device scope.
      // A new process reconstructs the pointer from its persisted backend.
      _storageQueue._publicationUncertain = true;
      rethrow;
    }
  }

  Future<void> _removeRecord(String? key) async {
    if (key == null || !key.startsWith(_recordPrefix)) return;
    try {
      await _storage.delete(key: key);
    } catch (e) {
      // Publication never relies on deletion. Failed cleanup can retain an
      // encrypted orphan, but cannot expose it through the committed pointer.
      Log.warning(
        'Failed to remove superseded verification (${e.runtimeType})',
        name: 'PendingVerificationService',
        category: LogCategory.auth,
      );
    }
  }

  Future<void> _removeRetiredInvite() async {
    try {
      await _storage.delete(key: _retiredInviteCodeKey);
    } catch (e) {
      Log.warning(
        'Failed to remove retired pending-verification invite data: $e',
        name: 'PendingVerificationService',
        category: LogCategory.auth,
      );
    }
  }

  Future<void> _deletePendingData() async {
    await Future.wait([
      _storage.delete(key: _slotA),
      _storage.delete(key: _slotB),
      _deleteLegacyData(),
    ]);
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

  Future<void> _clearNow() async {
    try {
      _storageQueue._ensurePublicationCertain();
      await _preferences.reload();
      final previousSlot = _preferences.getString(_committedSlotKey);
      await _publishSlot('none');
      await _removeRecord(previousSlot);
      await _deletePendingData();
      Log.info(
        'Cleared pending verification',
        name: 'PendingVerificationService',
        category: LogCategory.auth,
      );
    } catch (e) {
      Log.error(
        'Failed to clear pending verification: $e',
        name: 'PendingVerificationService',
        category: LogCategory.auth,
      );
      // Don't rethrow - clearing is best-effort
    }
  }

  /// Whether a complete, committed and unexpired verification can be restored.
  Future<bool> hasPending() async => await load() != null;
}
