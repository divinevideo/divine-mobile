// ABOUTME: D14 Lightning-address client for divine-name-server (/api/lightning/*).
// ABOUTME: Signs NIP-98 auth with full URL + payload tag and checks quote rows.

import 'dart:convert';
import 'dart:typed_data';

import 'package:cashu_client/cashu_client.dart';
import 'package:equatable/equatable.dart';
import 'package:http/http.dart' as http;
import 'package:meta/meta.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:wallet_repository/src/models/wallet_models.dart';

/// Maximum quote list pages read in one collection run (1,000 quotes).
const int kMaxLightningQuotePages = 5;

/// Maximum quotes reported in a single `POST /api/lightning/quotes/collected`.
const int kMaxCollectedQuotesPerBatch = 200;

/// Registered wallet state returned by `GET` or `PUT /api/lightning/wallet`.
@immutable
class LightningWalletRegistration extends Equatable {
  /// Creates a [LightningWalletRegistration].
  const LightningWalletRegistration({
    required this.mintUrl,
    required this.walletPubkeyXOnly,
    this.lightningAddress,
    this.updatedAt,
  });

  /// Registered normalized mint URL.
  final String mintUrl;

  /// Registered 64-char x-only wallet pubkey.
  final String walletPubkeyXOnly;

  /// Active Lightning address (`name@divine.video`), or `null` if unavailable.
  final String? lightningAddress;

  /// Optional server timestamp.
  final int? updatedAt;

  @override
  List<Object?> get props => [
    mintUrl,
    walletPubkeyXOnly,
    lightningAddress,
    updatedAt,
  ];
}

/// Outcome of `PUT /api/lightning/wallet`.
enum LightningWalletPutStatus {
  /// Wallet registration succeeded.
  ok,

  /// Account has no active claimed username (`409 no_active_username`).
  noActiveUsername,

  /// Mint not in server `LIGHTNING_ALLOWED_MINTS` (`400 mint_not_allowed`).
  mintNotAllowed,

  /// Feature disabled on server (`503`).
  featureDisabled,

  /// Other failure.
  failed,
}

/// Result of `PUT /api/lightning/wallet`.
@immutable
class LightningWalletPutResult extends Equatable {
  /// Creates a [LightningWalletPutResult].
  const LightningWalletPutResult({
    required this.status,
    this.registration,
  });

  /// Registration status.
  final LightningWalletPutStatus status;

  /// Registered wallet when [status] is [LightningWalletPutStatus.ok].
  final LightningWalletRegistration? registration;

  @override
  List<Object?> get props => [status, registration];
}

/// One pending Lightning-address quote row from `GET /api/lightning/quotes`.
@immutable
class PendingLightningQuoteRow extends Equatable {
  /// Creates a [PendingLightningQuoteRow].
  const PendingLightningQuoteRow({
    required this.mintUrl,
    required this.quoteId,
    required this.walletPubkeyXOnly,
    this.expiresAt,
    this.comment,
    this.createdAt,
  });

  /// Normalized mint URL.
  final String mintUrl;

  /// Path-safe mint quote ID.
  final String quoteId;

  /// 64-char lowercase x-only wallet pubkey the quote was locked to.
  final String walletPubkeyXOnly;

  /// Server-reported expiry Unix timestamp, or `null` if unreadable/missing.
  final int? expiresAt;

  /// Optional payer comment.
  final String? comment;

  /// Optional creation timestamp.
  final int? createdAt;

  @override
  List<Object?> get props => [
    mintUrl,
    quoteId,
    walletPubkeyXOnly,
    expiresAt,
    comment,
    createdAt,
  ];
}

/// One page returned by `GET /api/lightning/quotes`.
@immutable
class LightningQuotesPage extends Equatable {
  /// Creates a [LightningQuotesPage].
  const LightningQuotesPage({
    required this.quotes,
    this.nextCursor,
  });

  /// Validated quote rows on this page.
  final List<PendingLightningQuoteRow> quotes;

  /// Opaque cursor for the next page, or `null` on the last page.
  final String? nextCursor;

  @override
  List<Object?> get props => [quotes, nextCursor];
}

/// Returns whether [quoteId] is safe to interpolate into a mint request path
/// (printable ASCII, no `/ ? # % \`, and neither `.` nor `..`).
bool isSafeMintQuoteId(String quoteId) {
  if (quoteId.isEmpty || quoteId == '.' || quoteId == '..') return false;
  for (var i = 0; i < quoteId.length; i++) {
    final code = quoteId.codeUnitAt(i);
    if (code < 0x21 || code > 0x7e) return false;
    if (code == 0x2f || // /
        code == 0x3f || // ?
        code == 0x23 || // #
        code == 0x25 || // %
        code == 0x5c) {
      // \
      return false;
    }
  }
  return true;
}

/// Client for `divine-name-server`'s `/api/lightning/*` endpoints (D14).
class LightningAddressClient {
  /// Creates a [LightningAddressClient] targeting [baseUrl]
  /// (e.g. `https://names.divine.video`).
  LightningAddressClient({
    required String baseUrl,
    required NostrSigner signer,
    required String expectedAccountPubkey,
    http.Client? httpClient,
    bool allowInsecureLocalhost = false,
    Duration timeout = const Duration(seconds: 20),
  }) : baseUrl = normalizeMintUrl(
         baseUrl,
         allowInsecureLocalhost: allowInsecureLocalhost,
       ),
       _signer = signer,
       _expectedAccountPubkey = expectedAccountPubkey.toLowerCase(),
       _httpClient = httpClient ?? http.Client(),
       _ownsClient = httpClient == null,
       _allowInsecureLocalhost = allowInsecureLocalhost,
       _timeout = timeout;

  /// Normalized API base URL (no trailing slash).
  final String baseUrl;

  final NostrSigner _signer;
  final String _expectedAccountPubkey;
  final http.Client _httpClient;
  final bool _ownsClient;
  final bool _allowInsecureLocalhost;
  final Duration _timeout;

  /// Fetches the current wallet registration (`GET /api/lightning/wallet`),
  /// returning `null` if not registered (`404`) or unavailable.
  Future<LightningWalletRegistration?> getWallet() async {
    final url = '$baseUrl/api/lightning/wallet';
    final auth = await _buildNip98Header(url: url, method: 'GET');
    if (auth == null) return null;
    final response = await _send('GET', url, authHeader: auth);
    if (response.statusCode == 404 || response.statusCode == 503) return null;
    if (response.statusCode < 200 || response.statusCode >= 300) return null;
    return _parseRegistration(response.body);
  }

  /// Registers `(mintUrl, walletPubkeyXOnly)` via `PUT /api/lightning/wallet`.
  Future<LightningWalletPutResult> putWallet({
    required String mintUrl,
    required String walletPubkeyXOnly,
  }) async {
    final url = '$baseUrl/api/lightning/wallet';
    final body = jsonEncode(<String, String>{
      'mint_url': normalizeMintUrl(
        mintUrl,
        allowInsecureLocalhost: _allowInsecureLocalhost,
      ),
      'wallet_pubkey': normalizeXOnlyPubkey(walletPubkeyXOnly),
    });
    final auth = await _buildNip98Header(url: url, method: 'PUT', body: body);
    if (auth == null) {
      return const LightningWalletPutResult(
        status: LightningWalletPutStatus.failed,
      );
    }
    final response = await _send('PUT', url, authHeader: auth, body: body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return LightningWalletPutResult(
        status: LightningWalletPutStatus.ok,
        registration: _parseRegistration(response.body),
      );
    }
    if (response.statusCode == 503) {
      return const LightningWalletPutResult(
        status: LightningWalletPutStatus.featureDisabled,
      );
    }
    final errorCode = _readErrorCode(response.body);
    if (response.statusCode == 409 && errorCode == 'no_active_username') {
      return const LightningWalletPutResult(
        status: LightningWalletPutStatus.noActiveUsername,
      );
    }
    if (response.statusCode == 400 && errorCode == 'mint_not_allowed') {
      return const LightningWalletPutResult(
        status: LightningWalletPutStatus.mintNotAllowed,
      );
    }
    return const LightningWalletPutResult(
      status: LightningWalletPutStatus.failed,
    );
  }

  /// Fetches one page of unclaimed quotes (`GET /api/lightning/quotes`),
  /// signing the full URL including `?cursor=` when [cursor] is provided.
  Future<LightningQuotesPage?> getQuotesPage({String? cursor}) async {
    final url = cursor == null || cursor.isEmpty
        ? '$baseUrl/api/lightning/quotes'
        : '$baseUrl/api/lightning/quotes?cursor=${Uri.encodeQueryComponent(cursor)}';
    final auth = await _buildNip98Header(url: url, method: 'GET');
    if (auth == null) return null;
    final response = await _send('GET', url, authHeader: auth);
    if (response.statusCode < 200 || response.statusCode >= 300) return null;

    final raw = _decodeMap(response.body);
    if (raw == null || raw['quotes'] is! List) return null;
    final rows = <PendingLightningQuoteRow>[];
    for (final item in raw['quotes'] as List<dynamic>) {
      if (item is! Map<String, dynamic>) continue;
      final rawMint = item['mint_url'];
      final rawQuoteId = item['quote_id'];
      final rawPubkey = item['wallet_pubkey'];
      if (rawMint is! String || rawQuoteId is! String || rawPubkey is! String) {
        continue;
      }
      if (!isSafeMintQuoteId(rawQuoteId)) continue;
      final String normalizedMint;
      final String xOnly;
      try {
        normalizedMint = normalizeMintUrl(
          rawMint,
          allowInsecureLocalhost: _allowInsecureLocalhost,
        );
        xOnly = normalizeXOnlyPubkey(rawPubkey);
      } on CashuException {
        continue;
      }
      final rawExpires = item['expires_at'];
      final expiresAt = rawExpires is int ? rawExpires : null;
      final rawComment = item['comment'];
      final rawCreated = item['created_at'];
      rows.add(
        PendingLightningQuoteRow(
          mintUrl: normalizedMint,
          quoteId: rawQuoteId,
          walletPubkeyXOnly: xOnly,
          expiresAt: expiresAt,
          comment: rawComment is String ? rawComment : null,
          createdAt: rawCreated is int ? rawCreated : null,
        ),
      );
    }
    final rawCursor = raw['next_cursor'];
    return LightningQuotesPage(
      quotes: List<PendingLightningQuoteRow>.unmodifiable(rows),
      nextCursor: rawCursor is String && rawCursor.isNotEmpty
          ? rawCursor
          : null,
    );
  }

  /// Reports collected or dead expired quotes via
  /// `POST /api/lightning/quotes/collected` in batches of at most 200.
  Future<bool> markQuotesCollected(
    List<({String mintUrl, String quoteId})> quotes,
  ) async {
    if (quotes.isEmpty) return true;
    final url = '$baseUrl/api/lightning/quotes/collected';
    for (var i = 0; i < quotes.length; i += kMaxCollectedQuotesPerBatch) {
      final end = (i + kMaxCollectedQuotesPerBatch < quotes.length)
          ? i + kMaxCollectedQuotesPerBatch
          : quotes.length;
      final batch = quotes.sublist(i, end);
      final body = jsonEncode(<String, dynamic>{
        'quotes': batch
            .map(
              (q) => <String, String>{
                'mint_url': q.mintUrl,
                'quote_id': q.quoteId,
              },
            )
            .toList(),
      });
      final auth = await _buildNip98Header(
        url: url,
        method: 'POST',
        body: body,
      );
      if (auth == null) return false;
      final response = await _send('POST', url, authHeader: auth, body: body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }
    }
    return true;
  }

  /// Removes the Lightning-address registration (`DELETE /api/lightning/wallet`).
  Future<bool> deleteWallet({Future<Event?> Function(Event)? sign}) async {
    final url = '$baseUrl/api/lightning/wallet';
    final auth = await _buildNip98Header(
      url: url,
      method: 'DELETE',
      sign: sign,
    );
    if (auth == null) return false;
    final response = await _send('DELETE', url, authHeader: auth);
    return response.statusCode >= 200 && response.statusCode < 300;
  }

  /// Closes owned HTTP resources.
  void close() {
    if (_ownsClient) {
      _httpClient.close();
    }
  }

  Future<String?> _buildNip98Header({
    required String url,
    required String method,
    String? body,
    Future<Event?> Function(Event)? sign,
  }) async {
    final signerPubkey = (await _signer.getPublicKey())?.toLowerCase();
    // Never act unless the signer's pubkey matches the wallet's account.
    if (signerPubkey == null || signerPubkey != _expectedAccountPubkey) {
      return null;
    }
    final tags = <List<String>>[
      <String>['u', url],
      <String>['method', method.toUpperCase()],
      if (body != null)
        <String>[
          'payload',
          bytesToHex(sha256Bytes(Uint8List.fromList(utf8.encode(body)))),
        ],
    ];
    final event = Event(signerPubkey, WalletKind.httpAuth, tags, '');
    final signed = await (sign ?? _signer.signEvent)(event);
    if (signed == null) return null;
    final encoded = base64Encode(utf8.encode(jsonEncode(signed.toJson())));
    return 'Nostr $encoded';
  }

  Future<http.Response> _send(
    String method,
    String url, {
    required String authHeader,
    String? body,
  }) async {
    final request = http.Request(method, Uri.parse(url))
      ..followRedirects = false
      ..headers['Authorization'] = authHeader
      ..headers['Accept'] = 'application/json';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = body;
    }
    final streamed = await _httpClient.send(request).timeout(_timeout);
    return http.Response.fromStream(streamed).timeout(_timeout);
  }

  LightningWalletRegistration? _parseRegistration(String responseBody) {
    final raw = _decodeMap(responseBody);
    if (raw == null) return null;
    final wallet = raw['wallet'];
    if (wallet is! Map<String, dynamic>) return null;
    final rawMint = wallet['mint_url'];
    final rawPubkey = wallet['wallet_pubkey'];
    if (rawMint is! String || rawPubkey is! String) return null;
    try {
      final normalizedMint = normalizeMintUrl(
        rawMint,
        allowInsecureLocalhost: _allowInsecureLocalhost,
      );
      final xOnly = normalizeXOnlyPubkey(rawPubkey);
      final rawAddr = raw['lightning_address'];
      final rawUpdated = wallet['updated_at'];
      return LightningWalletRegistration(
        mintUrl: normalizedMint,
        walletPubkeyXOnly: xOnly,
        lightningAddress: rawAddr is String && rawAddr.isNotEmpty
            ? rawAddr
            : null,
        updatedAt: rawUpdated is int ? rawUpdated : null,
      );
    } on CashuException {
      return null;
    }
  }

  Map<String, dynamic>? _decodeMap(String body) {
    if (body.isEmpty) return null;
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  String? _readErrorCode(String body) {
    final map = _decodeMap(body);
    final code = map?['code'];
    return code is String ? code : null;
  }
}
