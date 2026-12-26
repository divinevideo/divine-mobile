// ABOUTME: Posts DM notify requests to a Divine relay over HTTP, and builds the
// ABOUTME: notify wiring for the current environment.

import 'dart:async';
import 'dart:convert';

import 'package:dm_repository/dm_repository.dart';
import 'package:http/http.dart' as http;
import 'package:openvine/models/environment_config.dart';
import 'package:unified_logger/unified_logger.dart';

/// [DmNotifyClient] over HTTP.
///
/// Logs a failed request by its HTTP status or the type of its error alone,
/// never a body: a request's body carries the recipient's push ticket, and
/// the relay's answer may quote it. The repository logs each outcome.
class DmNotifyHttpClient implements DmNotifyClient {
  /// Creates the client. [timeout] bounds each request.
  DmNotifyHttpClient({
    http.Client? httpClient,
    Duration timeout = const Duration(seconds: 10),
  }) : _httpClient = httpClient ?? http.Client(),
       _timeout = timeout;

  final http.Client _httpClient;
  final Duration _timeout;

  @override
  Future<DmNotifyOutcome> send({
    required Uri url,
    required String body,
    required String authorization,
  }) async {
    try {
      final request = http.Request('POST', url)
        // The ticket and proof authorize this exact endpoint, never a redirect.
        ..followRedirects = false
        ..headers.addAll({
          'Authorization': authorization,
          'Content-Type': 'application/json',
        })
        // Bytes, so the body sent is exactly the one the proof hashed.
        ..bodyBytes = utf8.encode(body);
      final response = await _httpClient
          .send(request)
          .then(http.Response.fromStream)
          .timeout(_timeout);
      final outcome = _outcomeOf(response.statusCode);
      if (outcome != DmNotifyOutcome.accepted) {
        _logFailure('HTTP ${response.statusCode}', outcome);
      }
      return outcome;
    } on Object catch (error) {
      // Unreachable, timed out or reset: the relay may take a later attempt.
      _logFailure('${error.runtimeType}', DmNotifyOutcome.retryable);
      return DmNotifyOutcome.retryable;
    }
  }

  static void _logFailure(String cause, DmNotifyOutcome outcome) => Log.warning(
    'DM alert request failed with $cause (${outcome.name})',
    name: 'DmNotifyHttpClient',
    category: LogCategory.api,
  );

  static DmNotifyOutcome _outcomeOf(int status) {
    if (status >= 200 && status < 300) return DmNotifyOutcome.accepted;
    if (status == 408 || status == 429 || status >= 500) {
      return DmNotifyOutcome.retryable;
    }
    return DmNotifyOutcome.rejected;
  }

  /// Closes the underlying HTTP client.
  void close() => _httpClient.close();
}

/// The DM notify wiring for [environment]: its relay's HTTP origin, which
/// signs and serves the endpoint, and the relay whose `OK` proves it stored a
/// wrap.
///
/// Alerts are disabled for a protected minor ([isRestricted]) and while the
/// flag is off, which also drops stored requests unsent. Until the flag's
/// stored value is loaded ([isFlagLoaded]) the status is unknown: nothing is
/// built and stored requests wait.
DmNotifyConfig dmNotifyConfigFor({
  required EnvironmentConfig environment,
  required DmNotifyClient client,
  required bool Function() isFlagOn,
  required bool Function() isFlagLoaded,
  required bool Function() isRestricted,
}) => DmNotifyConfig(
  client: client,
  url: Uri.parse('${environment.eventPublishBaseUrl}$dmNotifyPath'),
  relayUrl: environment.relayUrl,
  status: () {
    if (isRestricted()) return DmNotifyStatus.disabled;
    if (!isFlagLoaded()) return DmNotifyStatus.unknown;
    return isFlagOn() ? DmNotifyStatus.enabled : DmNotifyStatus.disabled;
  },
);
