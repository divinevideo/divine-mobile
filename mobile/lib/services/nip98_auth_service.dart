// ABOUTME: NIP-98 HTTP Authentication service for signing HTTP requests with Nostr events
// ABOUTME: Creates and signs authentication events per NIP-98 specification for backend API calls

import 'dart:async';
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/utils/sensitive_uri_for_logs.dart';
import 'package:unified_logger/unified_logger.dart';

/// Exception thrown by NIP-98 authentication operations
/// REFACTORED: Removed ChangeNotifier - now uses pure state management via Riverpod
class Nip98AuthException implements Exception {
  const Nip98AuthException(this.message, {this.code});
  final String message;
  final String? code;

  @override
  String toString() => 'Nip98AuthException: $message';
}

/// HTTP method types supported by NIP-98
enum HttpMethod {
  get('GET'),
  post('POST'),
  put('PUT'),
  delete('DELETE'),
  patch('PATCH');

  const HttpMethod(this.value);
  final String value;

  static HttpMethod? parse(String value) =>
      values.where((method) => method.value == value.toUpperCase()).firstOrNull;
}

/// NIP-98 authentication token containing the signed event
/// REFACTORED: Removed ChangeNotifier - now uses pure state management via Riverpod
class Nip98Token {
  const Nip98Token({
    required this.token,
    required this.signedEvent,
    required this.createdAt,
    required this.expiresAt,
  });
  final String token;
  final Event signedEvent;
  final DateTime createdAt;
  final DateTime expiresAt;

  /// Check if the token is expired
  bool get isExpired => !clock.now().isBefore(expiresAt);

  /// Get the authorization header value
  String get authorizationHeader => 'Nostr $token';

  @override
  String toString() => 'Nip98Token(expires: ${expiresAt.toIso8601String()})';
}

/// Service for creating NIP-98 HTTP authentication tokens
/// REFACTORED: Removed ChangeNotifier - now uses pure state management via Riverpod
class Nip98AuthService {
  Nip98AuthService({
    required AuthService authService,
    Duration Function()? elapsed,
  }) : _authService = authService {
    // Wall time can change during remote signing. Keep elapsed time monotonic;
    // an injected supplier lets tests advance signing time without real waits.
    final stopwatch = Stopwatch()..start();
    _elapsed = elapsed ?? () => stopwatch.elapsed;
    // Start periodic cache cleanup
    _cleanupTimer = Timer.periodic(
      _cacheCleanupInterval,
      (_) => _cleanupExpiredTokens(),
    );
  }
  final AuthService _authService;

  // Token cache to avoid repeated signing for identical requests
  final Map<String, Nip98Token> _tokenCache = {};
  // Funnelcake rejects NIP-98 auth events older than 60s, so keep a buffer.
  static const Duration _tokenValidityDuration = Duration(seconds: 45);
  static const Duration _cacheCleanupInterval = Duration(minutes: 15);
  static const _nonInteractiveRemoteTimeout = Duration(seconds: 15);

  Timer? _cleanupTimer;
  final Map<String, Duration> _serverOffsets = {};
  String? _cacheOwner;
  // Disposal releases resources. Legacy holders (including support identity
  // refresh) may still sign, but cannot resurrect the cache or cleanup timer.
  bool _disposed = false;
  late final Duration Function() _elapsed;
  int _clockRevision = 0;
  DateTime? _clockObservedAt;
  Duration _clockObservedElapsed = Duration.zero;

  void _invalidateOffsetsAfterClockJump() {
    final now = clock.now();
    final elapsed = _elapsed();
    final previous = _clockObservedAt;
    if (previous != null &&
        (now.difference(previous) - (elapsed - _clockObservedElapsed))
                .inMilliseconds
                .abs() >
            2000) {
      _clockRevision++;
      _serverOffsets.clear();
      clearTokenCache();
      Log.info(
        'Discarded learned server times after device clock change',
        name: 'Nip98AuthService',
        category: LogCategory.system,
      );
    }
    _clockObservedAt = now;
    _clockObservedElapsed = elapsed;
  }

  /// Records a fresh server time supplied by the trusted HTTP transport.
  /// Offsets are isolated by origin; a correction invalidates signed tokens.
  void updateServerTime(Uri uri, DateTime serverTime) {
    if (uri.scheme != 'https') return;
    _invalidateOffsetsAfterClockJump();
    final offset = serverTime.toUtc().difference(clock.now().toUtc());
    final previous = _serverOffsets[uri.origin];
    // HTTP dates have second precision. Avoid churning the cache for rounding
    // differences while still noticing actual clock corrections.
    if (previous != null && (previous - offset).inMilliseconds.abs() < 1000) {
      return;
    }
    _serverOffsets[uri.origin] = offset;
    _tokenCache.removeWhere((_, token) {
      final url = token.signedEvent.tags.firstWhere(
        (tag) => tag.length >= 2 && tag[0] == 'u',
      )[1];
      return Uri.parse(url).origin == uri.origin;
    });
    Log.info(
      'Learned NIP-98 server time for ${uri.origin}: offset ${offset.inSeconds}s',
      name: 'Nip98AuthService',
      category: LogCategory.system,
    );
  }

  int _timestamp(String url) {
    final offset = _serverOffsets[Uri.parse(url).origin] ?? Duration.zero;
    return clock.now().add(offset).millisecondsSinceEpoch ~/ 1000;
  }

  /// Create a NIP-98 authentication token for an HTTP request
  ///
  /// Signing and cache reuse share a 45 s budget within the 60 s max age.
  /// Before learning server time, slow clocks can expire tokens and fast
  /// clocks can exceed the server's future-skew allowance. The HTTP transport
  /// corrects either rejection and passes `reuseCached: false` on its retry.
  /// Passive callers disable [allowUserInteraction]; only their noninteractive
  /// remote signing is bounded, without shortening human approval flows.
  /// [payloadHash] accepts a precomputed SHA-256 of a binary/streamed body.
  /// Supply either [payload] or [payloadHash], never both.
  Future<Nip98Token?> createAuthToken({
    required String url,
    required HttpMethod method,
    String? payload,
    String? payloadHash,
    bool reuseCached = true,
    bool allowUserInteraction = true,
  }) async {
    if (!_authService.isAuthenticated) {
      Log.error(
        'Cannot create NIP-98 token - user not authenticated',
        name: 'Nip98AuthService',
        category: LogCategory.system,
      );
      return null;
    }

    try {
      if (payloadHash != null &&
          (payload != null ||
              !RegExp(r'^[0-9a-f]{64}$').hasMatch(payloadHash) ||
              (method != HttpMethod.post &&
                  method != HttpMethod.put &&
                  method != HttpMethod.patch))) {
        throw const Nip98AuthException('Invalid precomputed payload hash');
      }
      final bodyHash =
          payloadHash ?? sha256.convert(utf8.encode(payload ?? '')).toString();
      _invalidateOffsetsAfterClockJump();
      final owner = _authService.currentPublicKeyHex;
      if (_cacheOwner != owner) {
        clearTokenCache();
        _cacheOwner = owner;
      }
      final signingStarted = clock.now();
      final signingStartedElapsed = _elapsed();
      final uri = Uri.parse(url);
      if (uri.scheme != 'http' && uri.scheme != 'https') {
        throw const Nip98AuthException(
          'HTTP authentication requires an HTTP URL',
        );
      }
      final origin = uri.origin;
      // Create cache key for this request
      final cacheKey = _createCacheKey(url, method, bodyHash);

      // Check cache first
      final cachedToken = reuseCached && !_disposed
          ? _tokenCache[cacheKey]
          : null;
      if (cachedToken != null && !cachedToken.isExpired) {
        Log.debug(
          'Using cached NIP-98 token',
          name: 'Nip98AuthService',
          category: LogCategory.system,
        );
        return cachedToken;
      }

      final identity = _authService.currentIdentity;
      if (!allowUserInteraction &&
          identity != null &&
          !identity.canSignWithoutUserInteraction) {
        Log.info(
          'Skipped passive NIP-98 auth token for ${method.value} '
          '${redactUriStringForLogs(url)}: the current signer cannot sign '
          'silently (${_authService.authenticationSource.name})',
          name: 'Nip98AuthService',
          category: LogCategory.system,
        );
        return null;
      }

      Log.debug(
        '📱 Creating new NIP-98 auth token for ${method.value} $url',
        name: 'Nip98AuthService',
        category: LogCategory.system,
      );

      // Per NIP-98 spec, the u tag must include the full URL with query
      // parameters. Only strip the fragment (not sent over HTTP).
      final normalizedUrl = url.contains('#')
          ? url.substring(0, url.indexOf('#'))
          : url;

      Event? authEvent;
      // Another response may teach this origin's time while a remote signer
      // is working. Discard that signature and re-sign once within the same
      // budget; repeated corrections must not create an unbounded loop.
      for (var attempt = 0; attempt < 2; attempt++) {
        final clockOffset = _serverOffsets[origin];
        final clockRevision = _clockRevision;
        authEvent = await _createAuthEvent(
          url: normalizedUrl,
          method: method,
          payloadHash: bodyHash,
          allowUserInteraction: allowUserInteraction,
        );
        _invalidateOffsetsAfterClockJump();
        if (!_authService.isAuthenticated ||
            owner != _authService.currentPublicKeyHex ||
            _elapsed() - signingStartedElapsed >= _tokenValidityDuration) {
          return null;
        }
        if (clockOffset != _serverOffsets[origin] ||
            clockRevision != _clockRevision) {
          if (attempt == 1) return null;
          continue;
        }
        if (authEvent == null ||
            !_validateAuthEvent(authEvent, normalizedUrl, method)) {
          throw const Nip98AuthException(
            'Failed to create authentication event',
          );
        }
        break;
      }

      final expiresAt = clock.now().add(
        _tokenValidityDuration - (_elapsed() - signingStartedElapsed),
      );
      final eventJson = jsonEncode(authEvent!.toJson());
      final token = base64Encode(utf8.encode(eventJson));
      final nip98Token = Nip98Token(
        token: token,
        signedEvent: authEvent,
        createdAt: signingStarted,
        expiresAt: expiresAt,
      );

      // Cache the token
      if (!_disposed) _tokenCache[cacheKey] = nip98Token;

      Log.info(
        'Created NIP-98 token (expires: ${nip98Token.expiresAt})',
        name: 'Nip98AuthService',
        category: LogCategory.system,
      );
      Log.debug(
        '📱 Event ID: ${authEvent.id}',
        name: 'Nip98AuthService',
        category: LogCategory.system,
      );

      return nip98Token;
    } catch (e) {
      Log.error(
        'Failed to create NIP-98 token: $e',
        name: 'Nip98AuthService',
        category: LogCategory.system,
      );
      return null;
    }
  }

  /// Create a signed authentication event per NIP-98
  Future<Event?> _createAuthEvent({
    required String url,
    required HttpMethod method,
    required bool allowUserInteraction,
    required String payloadHash,
  }) async {
    try {
      final timestamp = _timestamp(url);

      // Create tags according to NIP-98
      final tags = <List<String>>[
        ['u', url], // URL tag
        ['method', method.value], // HTTP method tag
        ['created_at', timestamp.toString()], // Creation timestamp
      ];

      // Per NIP-98 spec, only include payload hash for requests with a body
      // (POST, PUT, PATCH). Omit entirely for GET and DELETE.
      if (method == HttpMethod.post ||
          method == HttpMethod.put ||
          method == HttpMethod.patch) {
        tags.add(['payload', payloadHash]);
      }

      // Create the event
      final boundRemote =
          !allowUserInteraction &&
          (_authService.currentIdentity?.signsRemotelyNonInteractive ?? false);
      final signing = allowUserInteraction
          ? _authService.createAndSignEvent(
              kind: 27235,
              content: '',
              tags: tags,
              createdAt: timestamp,
            )
          : _authService.createAndSignEvent(
              kind: 27235,
              content: '',
              tags: tags,
              createdAt: timestamp,
              allowUserInteraction: false,
            );
      final authEvent = boundRemote
          ? await signing.timeout(_nonInteractiveRemoteTimeout)
          : await signing;

      if (authEvent == null) {
        Log.error(
          'Failed to sign authentication event',
          name: 'Nip98AuthService',
          category: LogCategory.system,
        );
        return null;
      }

      return authEvent;
    } catch (e) {
      Log.error(
        'Error creating auth event: $e',
        name: 'Nip98AuthService',
        category: LogCategory.system,
      );
      return null;
    }
  }

  /// Validate that an authentication event is properly formatted
  bool _validateAuthEvent(Event event, String url, HttpMethod method) {
    try {
      // Check event kind
      if (event.kind != 27235) {
        Log.error(
          'Invalid event kind: ${event.kind}',
          name: 'Nip98AuthService',
          category: LogCategory.system,
        );
        return false;
      }

      // Check for required tags
      final tags = event.tags;

      final urlTag = tags.firstWhere(
        (tag) => tag.isNotEmpty && tag[0] == 'u',
        orElse: () => <String>[],
      );
      if (urlTag.isEmpty || urlTag[1] != url) {
        Log.error(
          'Missing or invalid URL tag',
          name: 'Nip98AuthService',
          category: LogCategory.system,
        );
        return false;
      }

      final methodTag = tags.firstWhere(
        (tag) => tag.isNotEmpty && tag[0] == 'method',
        orElse: () => <String>[],
      );
      if (methodTag.isEmpty || methodTag[1] != method.value) {
        Log.error(
          'Missing or invalid method tag',
          name: 'Nip98AuthService',
          category: LogCategory.system,
        );
        return false;
      }

      final createdAtTag = tags.firstWhere(
        (tag) => tag.isNotEmpty && tag[0] == 'created_at',
        orElse: () => <String>[],
      );
      if (createdAtTag.isEmpty) {
        Log.error(
          'Missing created_at tag',
          name: 'Nip98AuthService',
          category: LogCategory.system,
        );
        return false;
      }

      // Check timestamp is recent (within 60 seconds per NIP-98 spec)
      final tagTimestamp = int.tryParse(createdAtTag[1]);
      if (tagTimestamp == null) {
        Log.error(
          'Invalid timestamp format',
          name: 'Nip98AuthService',
          category: LogCategory.system,
        );
        return false;
      }

      final now = _timestamp(url);
      final timeDiff = (now - tagTimestamp).abs();
      if (timeDiff > 60) {
        // 60 seconds
        Log.error(
          'Timestamp too old: ${timeDiff}s',
          name: 'Nip98AuthService',
          category: LogCategory.system,
        );
        return false;
      }

      return true;
    } catch (e) {
      Log.error(
        'Auth event validation error: $e',
        name: 'Nip98AuthService',
        category: LogCategory.system,
      );
      return false;
    }
  }

  /// Create a cache key for request deduplication
  String _createCacheKey(String url, HttpMethod method, String? payload) {
    final components = [
      _authService.currentPublicKeyHex ?? '',
      url,
      method.value,
      payload ?? '',
    ];
    final combined = components.join('|');
    final hash = sha256.convert(utf8.encode(combined));
    return hash.toString();
  }

  /// Clean up expired tokens from cache
  void _cleanupExpiredTokens() {
    final expiredKeys = _tokenCache.entries
        .where((entry) => entry.value.isExpired)
        .map((entry) => entry.key)
        .toList();

    expiredKeys.forEach(_tokenCache.remove);

    if (expiredKeys.isNotEmpty) {
      Log.debug(
        '🧹 Cleaned up ${expiredKeys.length} expired NIP-98 tokens',
        name: 'Nip98AuthService',
        category: LogCategory.system,
      );
    }
  }

  /// Clear all cached tokens
  void clearTokenCache() {
    _tokenCache.clear();
    Log.debug(
      '🧹 Cleared all NIP-98 token cache',
      name: 'Nip98AuthService',
      category: LogCategory.system,
    );
  }

  /// Get cache statistics
  Map<String, dynamic> get cacheStats {
    final validTokens = _tokenCache.values
        .where((token) => !token.isExpired)
        .length;
    final expiredTokens = _tokenCache.values
        .where((token) => token.isExpired)
        .length;

    return {
      'total_cached': _tokenCache.length,
      'valid_tokens': validTokens,
      'expired_tokens': expiredTokens,
      'is_authenticated': _authService.isAuthenticated,
      'cleanup_interval_minutes': _cacheCleanupInterval.inMinutes,
      'token_validity_seconds': _tokenValidityDuration.inSeconds,
    };
  }

  /// Whether a retry still belongs to the active authenticated account.
  bool isCurrentOwner(String pubkey) =>
      _authService.isAuthenticated &&
      _authService.currentPublicKeyHex == pubkey;

  /// Whether this account's silent signing depends on a remote service.
  bool usesRemoteSilentSigner(String pubkey) =>
      isCurrentOwner(pubkey) &&
      (_authService.currentIdentity?.signsRemotelyNonInteractive ?? false);

  /// Check if we can create auth tokens (user is authenticated)
  bool get canCreateTokens => _authService.isAuthenticated;

  /// Get current user's public key for auth
  String? get currentUserPubkey => _authService.currentNpub;

  void dispose() {
    Log.debug(
      '📱️ Disposing Nip98AuthService',
      name: 'Nip98AuthService',
      category: LogCategory.system,
    );

    _disposed = true;
    _cleanupTimer?.cancel();
    _tokenCache.clear();
    _serverOffsets.clear();
  }
}
