// ABOUTME: Service for NIP-07 browser extension authentication (Alby, nos2x, Nostore)
// ABOUTME: Provides clean Dart interface for one-click Nostr login via browser extensions

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:nostr_sdk/signer/signer_failure.dart';
import 'package:openvine/services/nip07_interop.dart' as nip07;
import 'package:unified_logger/unified_logger.dart';

/// Authentication result from NIP-07 extension
class Nip07AuthResult {
  const Nip07AuthResult({
    required this.success,
    this.publicKey,
    this.errorMessage,
    this.errorCode,
  });

  factory Nip07AuthResult.success(String publicKey) =>
      Nip07AuthResult(success: true, publicKey: publicKey);

  factory Nip07AuthResult.failure(String message, {String? code}) =>
      Nip07AuthResult(success: false, errorMessage: message, errorCode: code);
  final bool success;
  final String? publicKey;
  final String? errorMessage;
  final String? errorCode;
}

/// Event signing result from NIP-07 extension
class Nip07SignResult {
  const Nip07SignResult({
    required this.success,
    this.signedEvent,
    this.errorMessage,
    this.errorCode,
  });

  factory Nip07SignResult.success(Map<String, dynamic> event) =>
      Nip07SignResult(success: true, signedEvent: event);

  factory Nip07SignResult.failure(String message, {String? code}) =>
      Nip07SignResult(success: false, errorMessage: message, errorCode: code);
  final bool success;
  final Map<String, dynamic>? signedEvent;
  final String? errorMessage;
  final String? errorCode;
}

/// Service for managing NIP-07 browser extension interactions
class Nip07Service {
  /// Talks to the extension the page exposes as `window.nostr`.
  ///
  /// The app owns one instance, shared by `AuthService` and `WebAuthService`
  /// through `nip07ServiceProvider` so both observe the same extension
  /// session (#8618). Off-web, [isAvailable] is false and nothing here
  /// touches the browser.
  Nip07Service() : _extensionOverride = null;

  /// Test seam: binds the service to [extension] instead of `window.nostr`,
  /// so the extension-facing paths can be exercised off-web.
  @visibleForTesting
  Nip07Service.withExtension(nip07.NostrExtension extension)
    : _extensionOverride = extension;

  final nip07.NostrExtension? _extensionOverride;

  String? _currentPublicKey;
  bool _isConnected = false;
  Map<String, dynamic>? _userRelays;

  /// The extension this service talks to, or null when none is present.
  nip07.NostrExtension? get _extension => _extensionOverride ?? nip07.nostr;

  /// Check if NIP-07 extension is available
  bool get isAvailable {
    if (_extensionOverride != null) return true;
    // Only available on web platform
    if (!kIsWeb) return false;
    return nip07.isNip07Available;
  }

  /// Check if user is currently connected via NIP-07
  bool get isConnected => _isConnected && _currentPublicKey != null;

  /// Get current user's public key
  String? get publicKey => _currentPublicKey;

  /// Get user's relay configuration (if available)
  Map<String, dynamic>? get userRelays => _userRelays;

  /// Detect available extension name for UI display
  String get extensionName {
    if (!isAvailable) return 'None';

    // Try to detect specific extensions based on available features
    try {
      final ext = _extension!;

      // Check for Alby-specific features
      if (ext.nip04 != null) {
        return 'Alby or compatible extension';
      }

      return 'Nostr extension';
    } catch (e) {
      return 'Unknown extension';
    }
  }

  /// Attempt to connect and authenticate with NIP-07 extension
  Future<Nip07AuthResult> connect() async {
    if (!isAvailable) {
      return Nip07AuthResult.failure(
        'No NIP-07 extension found. Please install Alby, nos2x, or another compatible extension.',
        code: 'EXTENSION_NOT_FOUND',
      );
    }

    try {
      Log.debug(
        '📱 Attempting NIP-07 authentication...',
        name: 'Nip07Service',
        category: LogCategory.system,
      );

      // Request public key from extension
      final pubkey = await nip07.safeNip07Call(() async {
        return _extension!.getPublicKey();
      }, 'get public key');

      // Validate the public key format
      if (pubkey.isEmpty || pubkey.length != 64) {
        return Nip07AuthResult.failure(
          'Invalid public key received from extension',
          code: 'INVALID_PUBKEY',
        );
      }

      if (_currentPublicKey != pubkey) {
        _userRelays = null;
      }
      _currentPublicKey = pubkey;
      _isConnected = true;

      Log.info(
        'NIP-07 authentication successful',
        name: 'Nip07Service',
        category: LogCategory.system,
      );
      Log.verbose(
        'Public key: ${pubkeyForLogs(pubkey)}',
        name: 'Nip07Service',
        category: LogCategory.system,
      );

      return Nip07AuthResult.success(pubkey);
    } on nip07.Nip07Exception catch (e) {
      Log.error(
        'NIP-07 authentication failed: ${e.message}',
        name: 'Nip07Service',
        category: LogCategory.system,
      );
      return Nip07AuthResult.failure(e.message, code: e.code);
    } catch (e) {
      Log.error(
        'Unexpected NIP-07 error: $e',
        name: 'Nip07Service',
        category: LogCategory.system,
      );
      return Nip07AuthResult.failure(
        'Unexpected error during authentication: $e',
        code: 'UNEXPECTED_ERROR',
      );
    }
  }

  /// Read the extension's relay list into [userRelays].
  ///
  /// Some extensions still expose the historical `getRelays` method even
  /// though it is no longer part of NIP-07. Read it lazily so a relay prompt
  /// cannot block silent startup reconnect.
  Future<Map<String, dynamic>?> loadUserRelays() async {
    if (!isConnected) return null;
    final connectedPubkey = _currentPublicKey;
    final cachedRelays = _userRelays;
    if (cachedRelays != null) return cachedRelays;

    try {
      final pending = _extension?.getRelays();
      if (pending == null) {
        Log.debug(
          'Extension does not implement getRelays',
          name: 'Nip07Service',
          category: LogCategory.system,
        );
        return null;
      }

      final relays = await pending;
      if (!isConnected || _currentPublicKey != connectedPubkey) {
        return null;
      }
      _userRelays = relays;
      Log.debug(
        'Retrieved ${_userRelays?.length ?? 0} relays from extension',
        name: 'Nip07Service',
        category: LogCategory.system,
      );
      return _userRelays;
    } catch (e) {
      Log.warning(
        'Could not read relays from extension: $e',
        name: 'Nip07Service',
        category: LogCategory.system,
      );
      // Not a critical error, continue without relays. Deliberately no
      // cache reset: the cache was null on entry, so the only value this
      // could erase is a concurrent read's result.
      return null;
    }
  }

  /// Sign a Nostr event using the browser extension
  Future<Nip07SignResult> signEvent(Map<String, dynamic> unsignedEvent) async {
    if (!isConnected) {
      return Nip07SignResult.failure(
        'Not connected to NIP-07 extension',
        code: 'NOT_CONNECTED',
      );
    }

    try {
      Log.verbose(
        'Signing event with NIP-07 extension...',
        name: 'Nip07Service',
        category: LogCategory.system,
      );

      // Convert Dart event to JavaScript format
      final jsEvent = nip07.dartEventToJs(unsignedEvent);

      // Sign the event
      final signedJsEvent = await nip07.safeNip07Call(
        () => _extension!.signEvent(jsEvent.toMap()),
        'sign event',
      );

      // Convert back to Dart format
      final signedEvent = signedJsEvent;

      // Validate the signed event
      if (signedEvent['sig'] == null || signedEvent['id'] == null) {
        return Nip07SignResult.failure(
          'Extension returned incomplete signed event',
          code: 'INCOMPLETE_SIGNATURE',
        );
      }

      Log.info(
        'Event signed successfully',
        name: 'Nip07Service',
        category: LogCategory.system,
      );
      Log.debug(
        '📋 Event ID: ${signedEvent['id']}',
        name: 'Nip07Service',
        category: LogCategory.auth,
      );

      return Nip07SignResult.success(signedEvent);
    } on nip07.Nip07Exception catch (e) {
      Log.error(
        'Event signing failed: ${e.message}',
        name: 'Nip07Service',
        category: LogCategory.system,
      );
      return Nip07SignResult.failure(e.message, code: e.code);
    } catch (e) {
      Log.error(
        'Unexpected signing error: $e',
        name: 'Nip07Service',
        category: LogCategory.system,
      );
      return Nip07SignResult.failure(
        'Unexpected error during event signing: $e',
        code: 'UNEXPECTED_ERROR',
      );
    }
  }

  /// Encrypts [message] for [recipientPubkey] with the extension's NIP-04.
  ///
  /// Follows the `NostrSigner` failure contract: returns `null` when no
  /// extension is connected or it has no NIP-04 support, throws
  /// [SignerRequestRefusedException] when the user rejects the request, and
  /// throws [Nip07Exception] when the extension fails it.
  Future<String?> encryptMessage(String recipientPubkey, String message) {
    final nip04 = _extension?.nip04;
    return _extensionCrypto(
      'nip04_encrypt',
      nip04 == null ? null : () => nip04.encrypt(recipientPubkey, message),
    );
  }

  /// Decrypts [encryptedMessage] from [senderPubkey] with the extension's
  /// NIP-04. Returns `null` and throws as [encryptMessage] does.
  Future<String?> decryptMessage(
    String senderPubkey,
    String encryptedMessage,
  ) {
    final nip04 = _extension?.nip04;
    return _extensionCrypto(
      'nip04_decrypt',
      nip04 == null
          ? null
          : () => nip04.decrypt(senderPubkey, encryptedMessage),
    );
  }

  /// Encrypts [message] for [recipientPubkey] with the extension's NIP-44.
  /// Returns `null` and throws as [encryptMessage] does.
  Future<String?> nip44EncryptMessage(
    String recipientPubkey,
    String message,
  ) {
    final nip44 = _extension?.nip44;
    return _extensionCrypto(
      'nip44_encrypt',
      nip44 == null ? null : () => nip44.encrypt(recipientPubkey, message),
    );
  }

  /// Decrypts [encryptedMessage] from [senderPubkey] with the extension's
  /// NIP-44. Returns `null` and throws as [encryptMessage] does.
  Future<String?> nip44DecryptMessage(
    String senderPubkey,
    String encryptedMessage,
  ) {
    final nip44 = _extension?.nip44;
    return _extensionCrypto(
      'nip44_decrypt',
      nip44 == null
          ? null
          : () => nip44.decrypt(senderPubkey, encryptedMessage),
    );
  }

  /// Denials that extensions send without the "User rejected" wording
  /// [nip07.safeNip07Call] recognises: nos2x rejects prompted and stored
  /// requests with the first, and Alby a stored denial with the second.
  static const _extensionDenials = {
    'Error: nos2x: denied',
    'Error: permission denied',
  };

  /// Runs an extension crypto [call] under the `NostrSigner` failure
  /// contract: `null` when there is nothing to call or the extension reports
  /// the method as not implemented, a refusal when the user rejects it, and
  /// the classified [Nip07Exception] for anything else.
  Future<String?> _extensionCrypto(
    String operation,
    Future<String> Function()? call,
  ) async {
    if (!isConnected || call == null) return null;
    try {
      return await nip07.safeNip07Call(call, operation);
    } on nip07.Nip07Exception catch (e, stackTrace) {
      switch (e.code) {
        case 'NOT_IMPLEMENTED':
          return null;
        case 'USER_REJECTED':
          throw SignerRequestRefusedException(operation, reason: e.message);
        default:
          final reply = e.originalError.toString();
          if (_extensionDenials.contains(reply)) {
            throw SignerRequestRefusedException(operation, reason: reply);
          }
          Log.error(
            '$operation failed: $e',
            name: 'Nip07Service',
            category: LogCategory.system,
            stackTrace: stackTrace,
          );
          rethrow;
      }
    }
  }

  /// Disconnect from the extension
  void disconnect() {
    _currentPublicKey = null;
    _isConnected = false;
    _userRelays = null;

    Log.info(
      '📱 Disconnected from NIP-07 extension',
      name: 'Nip07Service',
      category: LogCategory.system,
    );
  }

  /// Get connection status for debugging
  Map<String, dynamic> getDebugInfo() => {
    'isAvailable': isAvailable,
    'isConnected': isConnected,
    'publicKey': _currentPublicKey,
    'extensionName': extensionName,
    'hasRelays': _userRelays != null,
    'relayCount': _userRelays?.length ?? 0,
    'hasNip04': _extension?.nip04 != null,
    'hasNip44': _extension?.nip44 != null,
  };
}
