import 'dart:convert';

import 'package:app_version_client/app_version_client.dart';
import 'package:app_version_client/src/zapstore_relay_query.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

/// Fetches which versions the app's stores offer, and which one Divine
/// requires.
class AppVersionClient {
  /// Creates an [AppVersionClient].
  ///
  /// An optional [httpClient] and [connectWebSocket] can be provided for
  /// testing.
  AppVersionClient({
    http.Client? httpClient,
    WebSocketConnector connectWebSocket = WebSocketChannel.connect,
  }) : _httpClient = httpClient ?? http.Client(),
       _ownsHttpClient = httpClient == null,
       _connectWebSocket = connectWebSocket;

  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final WebSocketConnector _connectWebSocket;

  /// Fetches the latest release from GitHub.
  ///
  /// Throws [AppVersionFetchException] on network or parsing errors.
  Future<AppVersionInfo> fetchLatestRelease() async {
    final uri = Uri.parse(
      'https://api.github.com/repos/'
      '${AppVersionConstants.repoOwner}/'
      '${AppVersionConstants.repoName}/'
      'releases/latest',
    );

    try {
      final response = await _httpClient.get(
        uri,
        headers: {'Accept': 'application/vnd.github+json'},
      );

      if (response.statusCode != 200) {
        throw AppVersionFetchException(
          'GitHub API returned ${response.statusCode}',
        );
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final body = json['body'] as String? ?? '';

      return AppVersionInfo(
        latestVersion: json['tag_name'] as String,
        publishedAt: DateTime.parse(json['published_at'] as String),
        releaseNotesUrl: json['html_url'] as String,
        minimumVersion: _parseMinimumVersion(body),
        releaseHighlights: _parseHighlights(body),
        assetNames: _parseAssetNames(json['assets']),
      );
    } on AppVersionFetchException {
      rethrow;
    } catch (e) {
      throw AppVersionFetchException('Failed to fetch release info: $e');
    }
  }

  /// Fetches the version the U.S. App Store offers now.
  ///
  /// It can trail [fetchLatestRelease]: a GitHub release goes out without
  /// waiting for Apple's review, and some releases are Android only.
  ///
  /// Throws [AppVersionFetchException] on network or parsing errors, or when
  /// the store does not list the app.
  Future<AppStoreVersion> fetchAppStoreVersion() async {
    final uri = Uri.https('itunes.apple.com', '/lookup', {
      'id': AppVersionConstants.appStoreId,
    });

    try {
      final response = await _httpClient.get(uri);

      if (response.statusCode != 200) {
        throw AppVersionFetchException(
          'App Store lookup returned ${response.statusCode}',
        );
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final results = json['results'] as List<dynamic>;
      if (results.isEmpty) {
        throw const AppVersionFetchException(
          'App Store lookup returned no listing',
        );
      }

      final listing = results.first as Map<String, dynamic>;
      return AppStoreVersion(
        version: listing['version'] as String,
        releasedAt: DateTime.parse(
          listing['currentVersionReleaseDate'] as String,
        ),
        minimumOsVersion: listing['minimumOsVersion'] as String?,
      );
    } on AppVersionFetchException {
      rethrow;
    } catch (e) {
      throw AppVersionFetchException('Failed to fetch App Store version: $e');
    }
  }

  /// Fetches the newest releases Zapstore lists for Divine.
  ///
  /// Zapstore can trail [fetchLatestRelease]: each release is signed for it
  /// after it went out on GitHub.
  ///
  /// Throws [AppVersionFetchException] when Zapstore's relay cannot be reached
  /// or does not answer completely.
  Future<List<ZapstoreRelease>> fetchZapstoreReleases() async {
    WebSocketChannel? channel;
    try {
      channel = _connectWebSocket(AppVersionConstants.zapstoreRelay);
      return await queryZapstoreReleases(
        channel,
        appId: AppVersionConstants.zapstoreAppId,
        publisher: AppVersionConstants.zapstorePublisher,
      ).timeout(AppVersionConstants.requestTimeout);
    } catch (e) {
      throw AppVersionFetchException('Failed to fetch Zapstore releases: $e');
    } finally {
      // The answer is already in; how the relay closes does not matter.
      channel?.sink.close().ignore();
    }
  }

  /// Fetches the version Divine requires on [platform] from the document at
  /// [url], or null when it requires none.
  ///
  /// Throws [AppVersionFetchException] when the document cannot be fetched or
  /// is not a well-formed required-version document.
  Future<RequiredAppVersion?> fetchRequiredVersion(
    Uri url, {
    required RequiredVersionPlatform platform,
  }) async {
    try {
      final response = await _httpClient
          .get(url)
          .timeout(AppVersionConstants.requestTimeout);
      if (response.statusCode != 200) {
        throw AppVersionFetchException(
          'Required version returned ${response.statusCode}',
        );
      }
      return parseRequiredAppVersion(response.body, platform: platform);
    } on AppVersionFetchException {
      rethrow;
    } catch (e) {
      throw AppVersionFetchException('Failed to fetch required version: $e');
    }
  }

  String? _parseMinimumVersion(String body) {
    final match = AppVersionConstants.minimumVersionPattern.firstMatch(body);
    return match?.group(1);
  }

  List<String> _parseHighlights(String body) {
    return AppVersionConstants.highlightPattern
        .allMatches(body)
        .map((m) => m.group(1)!.trim())
        .take(5)
        .toList();
  }

  List<String> _parseAssetNames(Object? assets) => [
    for (final asset in (assets as List<dynamic>? ?? const []))
      (asset as Map<String, dynamic>)['name'] as String,
  ];

  /// Disposes the HTTP client if it was created internally.
  void dispose() {
    if (_ownsHttpClient) _httpClient.close();
  }
}

/// Thrown when fetching version info fails.
class AppVersionFetchException implements Exception {
  /// Creates an [AppVersionFetchException] with the given [message].
  const AppVersionFetchException(this.message);

  /// The error message.
  final String message;

  @override
  String toString() => 'AppVersionFetchException: $message';
}
