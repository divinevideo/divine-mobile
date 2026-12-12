import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:meta/meta.dart';
import 'package:quest_api_client/src/models/models.dart';
import 'package:quest_api_client/src/quest_client_exceptions.dart';

/// A signed NIP-98 `Authorization` header and the account that signed it.
@immutable
class QuestAuthorization {
  /// Creates an authorization.
  const QuestAuthorization({
    required this.authorizationHeader,
    required this.signerPubkey,
  });

  /// The full header value, `Nostr <base64 event>`.
  final String authorizationHeader;

  /// The hex public key that signed the kind 27235 event.
  final String signerPubkey;
}

/// Signs a NIP-98 authorization for one request.
///
/// [url] is the full request URL, query string included. For a request with a
/// body, [body] is the exact text sent, so the signer can add the `payload`
/// tag. Returns `null` when the account cannot sign right now.
typedef QuestAuthorizer =
    Future<QuestAuthorization?> Function({
      required Uri url,
      required String method,
      String? body,
    });

/// A progress response: the parsed progress and the body text it came from.
@immutable
class QuestProgressDocument {
  /// Creates a document.
  const QuestProgressDocument({required this.progress, required this.json});

  /// Parses [json], the body of a progress response.
  ///
  /// Throws a [FormatException] when [json] is not a valid progress document.
  factory QuestProgressDocument.parse(String json) {
    final progress = QuestProgress.fromJson(jsonDecode(json));
    if (progress == null) {
      throw const FormatException('not a quest progress document');
    }
    return QuestProgressDocument(progress: progress, json: json);
  }

  /// The parsed progress.
  final QuestProgress progress;

  /// The response body, exactly as received.
  final String json;
}

/// HTTP client for the 30 Days of Divine quest service.
///
/// Every request carries a NIP-98 authorization from [QuestAuthorizer]. The
/// signing account is the account the request reads or changes, so each
/// method takes the account's `pubkey` and refuses to send a request another
/// account signed.
class QuestApiClient {
  /// Creates a client.
  QuestApiClient({
    required QuestAuthorizer authorize,
    http.Client? httpClient,
    Uri? baseUri,
    Duration timeout = defaultTimeout,
  }) : _authorize = authorize,
       _httpClient = httpClient ?? http.Client(),
       _baseUri = baseUri ?? defaultBaseUri,
       _timeout = timeout;

  /// The production quest service.
  static final Uri defaultBaseUri = Uri.parse(
    'https://badges.divine.video/v1/quests/thirty-days',
  );

  /// How long a request may take, signing excluded.
  static const Duration defaultTimeout = Duration(seconds: 15);

  final QuestAuthorizer _authorize;
  final http.Client _httpClient;
  final Uri _baseUri;
  final Duration _timeout;

  /// Reads the progress of [pubkey]'s account, in the IANA [timeZone].
  ///
  /// Throws:
  ///
  /// * [QuestAuthorizationException] when the account cannot sign.
  /// * [QuestNetworkException] when the request fails or times out.
  /// * [QuestApiError] for an error response.
  /// * [QuestInvalidResponseException] for a malformed success body.
  Future<QuestProgressDocument> fetchProgress({
    required String pubkey,
    required String timeZone,
  }) async {
    final response = await _send(
      pubkey: pubkey,
      method: 'GET',
      url: _resolve('progress').replace(queryParameters: {'tz': timeZone}),
    );
    return _parseProgress(response);
  }

  /// Reports an app-confirmed quest done for [pubkey]'s account.
  ///
  /// Returns the updated progress. Throws the same exceptions as
  /// [fetchProgress].
  Future<QuestProgressDocument> reportQuest({
    required String pubkey,
    required QuestReport report,
  }) async {
    final response = await _send(
      pubkey: pubkey,
      method: 'POST',
      url: _resolve('reports'),
      body: report.toJson(),
    );
    return _parseProgress(response);
  }

  /// Records who invited [pubkey]'s account.
  ///
  /// Throws [QuestAuthorizationException], [QuestNetworkException] or
  /// [QuestApiError].
  Future<void> recordReferral({
    required String pubkey,
    required QuestReferral referral,
  }) async {
    await _send(
      pubkey: pubkey,
      method: 'POST',
      url: _resolve('referral'),
      body: referral.toJson(),
    );
  }

  /// Saves a finisher's New Diviners choice for [pubkey]'s account.
  ///
  /// Throws [QuestAuthorizationException], [QuestNetworkException] or
  /// [QuestApiError].
  Future<void> setFeaturing({
    required String pubkey,
    required QuestFeaturingChoice choice,
  }) async {
    await _send(
      pubkey: pubkey,
      method: 'PUT',
      url: _resolve('featuring'),
      body: choice.toJson(),
    );
  }

  /// Releases the HTTP client.
  void close() => _httpClient.close();

  Uri _resolve(String path) {
    final base = _baseUri.path.endsWith('/')
        ? _baseUri
        : _baseUri.replace(path: '${_baseUri.path}/');
    return base.resolve(path);
  }

  Future<http.Response> _send({
    required String pubkey,
    required String method,
    required Uri url,
    Map<String, Object>? body,
  }) async {
    final text = body == null ? null : jsonEncode(body);
    final authorization = await _authorize(
      url: url,
      method: method,
      body: text,
    );
    if (authorization == null) {
      throw const QuestAuthorizationException('the account cannot sign');
    }
    if (authorization.signerPubkey != pubkey) {
      throw const QuestAuthorizationException('another account signed');
    }
    // The signature covers this exact URL, so a redirect must not be followed.
    final request = http.Request(method, url)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json'
      ..headers['Authorization'] = authorization.authorizationHeader;
    if (text != null) {
      request
        ..headers['Content-Type'] = 'application/json'
        ..body = text;
    }
    final http.Response response;
    try {
      final streamed = await _httpClient.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed).timeout(_timeout);
    } on http.ClientException catch (e) {
      throw QuestNetworkException(e.message);
    } on TimeoutException {
      throw const QuestNetworkException('timed out');
    } on Exception catch (e) {
      // IOClient wraps only SocketException and HttpException, so a failed
      // TLS handshake or a connection lost mid-body arrives unwrapped.
      throw QuestNetworkException('$e');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw QuestApiError.fromResponse(
        response.statusCode,
        utf8.decode(response.bodyBytes, allowMalformed: true),
      );
    }
    return response;
  }

  QuestProgressDocument _parseProgress(http.Response response) {
    try {
      return QuestProgressDocument.parse(utf8.decode(response.bodyBytes));
    } on FormatException catch (e) {
      throw QuestInvalidResponseException(e.message);
    }
  }
}
