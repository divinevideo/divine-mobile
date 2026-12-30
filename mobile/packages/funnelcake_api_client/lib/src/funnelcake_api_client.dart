// ABOUTME: HTTP client for the Funnelcake REST API (ClickHouse analytics).
// ABOUTME: Provides methods for fetching video data with engagement metrics.

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:funnelcake_api_client/src/exceptions.dart';
import 'package:funnelcake_api_client/src/guarded_http_request.dart';
import 'package:funnelcake_api_client/src/leaderboard_period.dart';
import 'package:funnelcake_api_client/src/models/models.dart';
import 'package:funnelcake_api_client/src/user_agent.dart';
import 'package:http/http.dart' as http;
import 'package:meta/meta.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:unified_logger/unified_logger.dart';

/// Source split for the v2 popular feed.
enum PopularVideosVariant {
  /// New/native Divine videos, excluding imported Vine archive items.
  native,

  /// Imported classic Vine archive items only.
  classic,
}

/// Public author activity families served by the index.
enum ProfileActivity {
  /// All reaction kinds of content. Repositories select positive reactions.
  reactions('7', {EventKind.reaction}),

  /// Generic reposts.
  reposts('16', {EventKind.genericRepost}),

  /// Text comments and vertical video candidates for video replies.
  comments('comments', {EventKind.comment, EventKind.videoVertical});

  const ProfileActivity(this._path, this._kinds);
  final String _path;
  final Set<int> _kinds;
}

/// A raw page, before local filtering or deduplication.
class ProfileActivityPage {
  /// Creates a page ordered by descending creation time and event id.
  const ProfileActivityPage({required this.events, this.nextCursor})
    : visibilityDenied = false;

  /// An author-wide denial invalidates earlier pages, unlike an empty page.
  const ProfileActivityPage.denied()
    : events = const [],
      nextCursor = null,
      visibilityDenied = true;

  /// Whether the author’s activity is unavailable publicly.
  final bool visibilityDenied;

  /// Events scoped to the requested author and activity.
  final List<Event> events;

  /// Opaque continuation within the same second, absent at the end.
  final String? nextCursor;
}

/// HTTP client for the Funnelcake REST API.
///
/// Funnelcake provides a ClickHouse-backed analytics API that offers
/// faster queries than Nostr relays for video data and engagement metrics.
///
/// **Stateless:** This client has no in-memory caching — every call hits
/// the network. Callers that need request deduplication or stale-while-
/// revalidate behavior should manage that at a higher layer.
///
/// **Errors:** Unlike the legacy analytics service (which often returned
/// empty lists on HTTP failures), this client throws typed subclasses of
/// `FunnelcakeException` (for example `FunnelcakeApiException`,
/// `FunnelcakeTimeoutException`). Call sites should use `try`/`catch`.
///
/// Example usage:
/// ```dart
/// final client = FunnelcakeApiClient(
///   baseUrl: 'https://api.example.com',
/// );
///
/// final videos = await client.getVideosByAuthor(pubkey: 'abc123');
/// ```
class FunnelcakeApiClient {
  /// Creates a new [FunnelcakeApiClient] instance.
  ///
  /// [baseUrl] is the base URL for the Funnelcake API
  /// (e.g., 'https://api.example.com').
  /// [httpClient] is an optional HTTP client for making requests.
  /// [timeout] bounds a whole call, not a single attempt: a GET spends it
  /// across every retry and backoff wait, so retrying never multiplies a
  /// caller's worst case (defaults to 15 seconds).
  /// [retryBaseDelay] seeds the backoff between GET retries; pass
  /// [Duration.zero] in tests to keep suites fast.
  FunnelcakeApiClient({
    required String baseUrl,
    http.Client? httpClient,
    Duration timeout = const Duration(seconds: 15),
    Duration retryBaseDelay = const Duration(milliseconds: 300),
    String moderationProfile = defaultModerationProfile,
    String? appVersion,
  }) : _baseUrl = baseUrl.endsWith('/')
           ? baseUrl.substring(0, baseUrl.length - 1)
           : baseUrl,
       _httpClient = httpClient ?? http.Client(),
       _ownsHttpClient = httpClient == null,
       _timeout = timeout,
       _retryBaseDelay = retryBaseDelay,
       _moderationProfile = moderationProfile,
       _appVersion = appVersion;

  final String? _appVersion;

  /// Total attempts an idempotent GET makes before giving up.
  ///
  /// Reads retry because a flaky last mile is far more likely than the API
  /// being down: the production host is CDN-replicated, so a GET that fails
  /// once usually succeeds moments later on the same connection.
  static const int maxGetAttempts = 3;

  /// Upper bound on a single backoff wait, before jitter.
  static const Duration _maxRetryDelay = Duration(seconds: 4);

  /// Default moderation profile sent with video-bearing Funnelcake requests.
  static const String defaultModerationProfile = 'default';

  /// Sort key for profile searches ordered by follower count.
  static const String profileSortFollowers = 'followers';

  /// Sort key for profile searches ordered by match strength, then creator
  /// activity: followers, videos, loops, a profile picture and recent posts.
  static const String profileSortRelevance = 'relevance';

  /// Server-side cap on the engagement-list endpoints, used as the default
  /// page size for [getVideoLikers].
  ///
  /// Larger values are clamped to this by the API, so a video with more
  /// likers than this needs more than one request: pass the response's
  /// `nextCursor` back as `cursor` until it comes back null (#9358).
  static const int maxVideoLikersLimit = 500;

  static const Set<String> _diagnosticStructuralKeys = {
    'categories',
    'data',
    'error',
    'followers',
    'following',
    'hashtags',
    'items',
    'message',
    'notifications',
    'pagination',
    'profiles',
    'results',
    'status',
    'success',
    'videos',
  };

  /// Sink used to surface warning-level diagnostics from static helpers such
  /// as [_unwrapListResponse].
  ///
  /// Defaults to routing through `unified_logger`'s [Log.warning] (the
  /// repo-wide logging contract). Tests override this to assert that envelope
  /// regressions are surfaced rather than silently swallowed; production code
  /// should leave it untouched.
  @visibleForTesting
  static void Function(String message) warningLogger = _defaultWarningLogger;

  static void _defaultWarningLogger(String message) {
    Log.warning(
      message,
      name: 'FunnelcakeApiClient',
      category: LogCategory.api,
    );
  }

  final String _baseUrl;
  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final Duration _timeout;
  final Duration _retryBaseDelay;
  final String _moderationProfile;
  final math.Random _retryJitter = math.Random();
  bool _isDisposed = false;

  /// Whether the API is available (has a non-empty base URL).
  bool get isAvailable => _baseUrl.isNotEmpty;

  /// Whether [dispose] has been called, so a caller can tell a failure caused
  /// by its owner's teardown from a real one. A GET is refused after that;
  /// other requests fail once the HTTP client is closed along with it.
  bool get isDisposed => _isDisposed;

  /// The base URL for the API.
  @visibleForTesting
  String get baseUrl => _baseUrl;

  /// Performs an idempotent GET, retrying transient failures.
  ///
  /// Retries cover the two shapes a flaky connection produces: a thrown
  /// transport error (timeout, dropped socket) and a retryable status
  /// (429, 5xx). A definitive answer — including 404 — is returned on the
  /// first attempt, because absence is information and must not be
  /// confused with an unreachable server.
  ///
  /// [_timeout] bounds the whole call, not one attempt: every attempt and
  /// backoff wait draws from the same budget. A caller's worst case is
  /// therefore unchanged by retrying — which matters because callers await
  /// this inline (the login pre-fetch blocks the post-auth redirect on it),
  /// and a per-attempt bound would have multiplied that stall by
  /// [maxGetAttempts]. Domain-specific authoritative refusals may pass
  /// `terminalStatusCodes` to [_retryRead] to bypass retries. The trade is
  /// that a request which burns the entire
  /// budget in one attempt is not retried; the fast failures a flaky link
  /// actually produces — reset sockets, refused connections, 5xx — leave
  /// almost the whole budget intact and still get every attempt.
  Future<http.Response> _get(Uri uri) => _retryRead(uri, () => _sendGet(uri));

  Future<http.Response> _sendGet(Uri uri, {String? sessionTopics}) =>
      _httpClient.get(
        uri,
        headers: {
          if (sessionTopics != null && sessionTopics.isNotEmpty)
            'X-Divine-Session-Topics': sessionTopics,
          'Accept': 'application/json',
          ...buildDivineClientHeaders(appVersion: _appVersion),
        },
      );

  /// Retries an idempotent read within one shared timeout budget.
  Future<http.Response> _retryRead(
    Uri uri,
    Future<http.Response> Function() request, {
    Set<int> terminalStatusCodes = const {},
  }) async {
    final elapsed = Stopwatch()..start();
    Duration remaining() => _timeout - elapsed.elapsed;

    var attempt = 0;
    while (true) {
      // An injected client is closed by its owner, not by [dispose], so
      // refuse here rather than send on a client that may already be closed.
      if (_isDisposed) {
        throw http.ClientException(
          'HTTP request failed. FunnelcakeApiClient was disposed.',
          uri,
        );
      }
      attempt++;
      try {
        final response = await request().timeout(remaining());

        if (!terminalStatusCodes.contains(response.statusCode) &&
            _canRetry(attempt, remaining()) &&
            _isRetryableStatus(response.statusCode)) {
          await _awaitRetryDelay(attempt, remaining());
          continue;
        }
        return response;
      } on TimeoutException catch (e) {
        // Future.timeout sets duration; transport timeouts constructed by
        // the client stack usually do not. The former has spent this call's
        // whole budget and must not start another attempt.
        if (e.duration != null) rethrow;
        if (!_canRetry(attempt, remaining())) rethrow;
        await _awaitRetryDelay(attempt, remaining());
      } on FunnelcakeException {
        // Domain or retirement errors (such as a retired account request) are
        // terminal and must abort immediately rather than consume retry budget.
        rethrow;
      } on Object {
        // Any remaining throw is transport-level and worth another attempt.
        if (!_canRetry(attempt, remaining())) rethrow;
        await _awaitRetryDelay(attempt, remaining());
      }
    }
  }

  /// Whether another GET attempt is allowed after [attempt] failed, with
  /// [remaining] left of the call's timeout budget.
  ///
  /// Never after [dispose]: closing the client aborts the attempt in flight,
  /// and that failure is not a flaky link worth retrying (#10291).
  bool _canRetry(int attempt, Duration remaining) =>
      !_isDisposed && attempt < maxGetAttempts && remaining > Duration.zero;

  /// Whether [statusCode] represents a failure the server may recover from.
  bool _isRetryableStatus(int statusCode) =>
      statusCode == 429 || (statusCode >= 500 && statusCode < 600);

  /// Waits out the backoff for [attempt], using full jitter so clients that
  /// lost the same flaky link do not retry in lockstep when it returns.
  ///
  /// Never waits longer than [remaining], so backoff cannot overrun the
  /// call's timeout budget on its own.
  Future<void> _awaitRetryDelay(int attempt, Duration remaining) async {
    if (_retryBaseDelay == Duration.zero) return;
    final exponential = _retryBaseDelay.inMilliseconds * (1 << (attempt - 1));
    final capped = math.min(
      math.min(exponential, _maxRetryDelay.inMilliseconds),
      remaining.inMilliseconds,
    );
    if (capped <= 0) return;
    await Future<void>.delayed(
      Duration(milliseconds: _retryJitter.nextInt(capped + 1)),
    );
  }

  Future<http.Response> _post(
    Uri uri, {
    required Object body,
    bool retryRead = false,
  }) {
    Future<http.Response> request() => _httpClient.post(
      uri,
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        ...buildDivineClientHeaders(appVersion: _appVersion),
      },
      body: jsonEncode(body),
    );
    return retryRead ? _retryRead(uri, request) : request().timeout(_timeout);
  }

  Map<String, String> _diagnosticHeaders(http.Response response) {
    const headerNames = <String>[
      'x-request-id',
      'x-correlation-id',
      'traceparent',
      'cf-ray',
      'x-amzn-trace-id',
      'server-timing',
    ];

    return {
      for (final name in headerNames)
        if (response.headers[name]?.isNotEmpty ?? false)
          name: response.headers[name]!,
    };
  }

  Map<String, String> _videoQueryParameters(Map<String, String> params) {
    return <String, String>{
      ...params,
      'nsfw': 'show',
      'moderation_profile': _moderationProfile,
    };
  }

  void _addViewerPreferenceQueryParameters(
    Map<String, String> queryParams, {
    List<String> preferredLanguages = const [],
    String? viewerCountry,
  }) {
    final languages = preferredLanguages
        .map((language) => language.trim())
        .where((language) => language.isNotEmpty)
        .toList();
    if (languages.isNotEmpty) {
      queryParams['preferred_languages'] = languages.join(',');
    }

    final country = viewerCountry?.trim();
    if (country != null && country.isNotEmpty) {
      queryParams['viewer_country'] = country;
    }
  }

  /// Unwraps a funnelcake list response that may be either a raw JSON array
  /// (legacy / `legacy-array-response` flag on) or the post-#238 envelope
  /// shape `{"data": [...], "pagination": {"has_more": bool, "next_cursor":
  /// string|null, "next_offset": int|null}}`.
  ///
  /// Returns a record with:
  /// - `items`: the list of raw JSON objects.
  /// - `hasMore`: `true`/`false` from the envelope; `null` for raw arrays
  ///   (caller should apply its own heuristic, e.g. `items.length >= limit`).
  /// - `nextCursor`: opaque cursor string from the envelope, or `null` when
  ///   the raw-array shape is used (caller computes its own cursor).
  ///
  /// Mirrors the `unwrapListResponse<T>` helper in divine-web#277.
  static ({List<dynamic> items, bool? hasMore, String? nextCursor})
  _unwrapListResponse(Object? decoded, {bool requireValidPage = false}) {
    if (decoded is List) {
      return (items: decoded, hasMore: null, nextCursor: null);
    }
    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'];
      if (data is List) {
        final pagination = decoded['pagination'];
        bool? hasMore;
        String? nextCursor;
        if (pagination is Map<String, dynamic>) {
          hasMore = pagination['has_more'] as bool?;
          final rawCursor = pagination['next_cursor'];
          final rawOffset = pagination['next_offset'];
          if (rawCursor != null) {
            nextCursor = rawCursor.toString();
          } else if (rawOffset != null) {
            nextCursor = rawOffset.toString();
          }
        }
        return (items: data, hasMore: hasMore, nextCursor: nextCursor);
      }
    }
    if (requireValidPage) {
      throw const FunnelcakeException('Invalid video page response');
    }
    // Unrecognised shape — log so envelope regressions are visible, then
    // return empty so callers never throw.
    warningLogger(
      'Unrecognised funnelcake list response shape; returning empty list. '
      'shape=${_describeShape(decoded)}',
    );
    return (items: const <dynamic>[], hasMore: false, nextCursor: null);
  }

  /// Builds a short, non-sensitive description of an unrecognised decoded
  /// response for diagnostic logging.
  ///
  /// Avoids dumping full response bodies (which may be large or contain user
  /// data); reports the runtime type plus, for maps, key counts and a small
  /// allow-list of structural keys. Unknown keys are counted rather than
  /// emitted because malformed responses may carry user data in key position.
  static String _describeShape(Object? decoded) {
    if (decoded == null) {
      return 'null';
    }
    if (decoded is Map) {
      final keys = decoded.keys.map((key) => '$key').toSet();
      final structuralKeys =
          keys.where(_diagnosticStructuralKeys.contains).toList()..sort();
      final unknownKeyCount = keys.length - structuralKeys.length;
      return 'Map('
          'keyCount: ${keys.length}, '
          'structuralKeys: [${structuralKeys.join(', ')}], '
          'unknownKeyCount: $unknownKeyCount'
          ')';
    }
    return decoded.runtimeType.toString();
  }

  static int? _parseIntPageToken(String? value) {
    if (value == null) return null;
    return int.tryParse(value);
  }

  /// Builds the notifications endpoint URI for a user.
  ///
  /// The returned URI includes the same query parameters used by
  /// [getNotifications] so callers can sign the exact request URL.
  Uri notificationsUri({
    required String pubkey,
    int limit = 50,
    String? cursor,
    String? cursorId,
    List<String>? types,
  }) {
    // Server timestamps are Unix seconds, not milliseconds.
    final effectiveBefore =
        cursor ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000).toString();
    final queryParams = <String, String>{
      'limit': '$limit',
      'before': effectiveBefore,
      'before_id': ?cursorId,
      if (types != null && types.isNotEmpty) 'types': types.join(','),
    };

    return Uri.parse(
      '$_baseUrl/api/users/$pubkey/notifications',
    ).replace(queryParameters: queryParams);
  }

  /// Returns the full mark-notifications-read URI for the given user.
  ///
  /// Callers building NIP-98 auth headers must sign the same URL that the
  /// HTTP request will use, including scheme + host. Use this helper to
  /// avoid signing a path-only URL while the request goes out to a full
  /// origin (the resulting `URL mismatch` 401 is the precise failure mode
  /// PR #4034's rollback semantics treat as a hard failure).
  Uri notificationsReadUri({required String pubkey}) =>
      Uri.parse('$_baseUrl/api/users/$pubkey/notifications/read');

  static final _signatureHex = RegExp(r'^[0-9a-fA-F]{128}$');

  /// Reads a single public profile page. A visibility denial is authoritative.
  /// Make one bounded attempt so an unavailable index leaves time for the
  /// repository's relay read. A cursor takes precedence over the time bound.
  Future<ProfileActivityPage> getProfileActivity(
    String pubkey,
    ProfileActivity activity, {
    required int limit,
    int? until,
    String? cursor,
  }) async {
    if (!isAvailable || isDisposed) {
      throw const FunnelcakeNotConfiguredException();
    }
    final uri =
        Uri.parse(
          '$_baseUrl/api/users/${Uri.encodeComponent(pubkey)}/activity/${activity._path}',
        ).replace(
          queryParameters: {
            'limit': '$limit',
            if (cursor != null)
              'cursor': cursor
            else if (until != null)
              'until': '$until',
          },
        );
    try {
      const budget = Duration(seconds: 2);
      final response = await _sendGet(
        uri,
      ).timeout(_timeout < budget ? _timeout : budget);
      if (response.statusCode == 401 || response.statusCode == 403) {
        return const ProfileActivityPage.denied();
      }
      if (response.statusCode != 200) {
        throw FunnelcakeApiException(
          message: 'Profile activity unavailable',
          statusCode: response.statusCode,
        );
      }
      final body =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final rows = body['events'] as List<dynamic>;
      final next = body['next_cursor'] as String?;
      if (rows.length > limit ||
          (next != null && (next.isEmpty || next == cursor || rows.isEmpty))) {
        throw const FormatException();
      }
      final events = <Event>[];
      for (final row in rows) {
        final event = Event.fromJson(row as Map<String, dynamic>);
        if (event.pubkey != pubkey ||
            !activity._kinds.contains(event.kind) ||
            !NostrHexUtils.isValidEventId(event.id) ||
            !_signatureHex.hasMatch(event.sig) ||
            event.createdAt < 0 ||
            event.createdAt > 0xffffffff ||
            (cursor == null && until != null && event.createdAt > until)) {
          throw const FormatException();
        }
        events.add(event);
      }
      return ProfileActivityPage(events: events, nextCursor: next);
    } on FunnelcakeException {
      rethrow;
    } on Object {
      // Event.fromJson also rejects malformed fields with failed Dart casts.
      throw const FunnelcakeException('Unable to read profile activity');
    }
  }

  /// Exact URL to bind in the activity request's NIP-98 signature.
  Uri get notificationActivityUri =>
      Uri.parse('$_baseUrl/api/v2/notifications/activity');

  /// Reports visibility without changing notification read state.
  ///
  /// A 204 acknowledges applied, duplicate, and stale sequences alike.
  /// Callers retry uncertain requests with the same [update] and fresh auth.
  /// [isCurrent] lets supporting transports reject retired lifecycle retries.
  /// [timeout] overrides the client's default request timeout when a caller
  /// needs a tighter bound (such as an iOS background transition).
  Future<void> recordNotificationActivity(
    NotificationActivityUpdate update, {
    Map<String, String>? authHeaders,
    bool Function()? isCurrent,
    Duration? timeout,
  }) async {
    if (!isAvailable) throw const FunnelcakeNotConfiguredException();
    final uri = notificationActivityUri;
    try {
      final request = isCurrent == null
          ? http.Request('POST', uri)
          : GuardedHttpRequest('POST', uri, isCurrent: isCurrent);
      request.headers.addAll({
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        ...buildDivineClientHeaders(appVersion: _appVersion),
        ...?authHeaders,
      });
      request.body = update.body;
      final response = await _httpClient
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout ?? _timeout);
      if (response.statusCode != 204) {
        throw FunnelcakeApiException(
          message: 'Failed to report notification activity',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } on Object {
      throw const FunnelcakeException('Notification activity request failed');
    }
  }

  /// Builds the JSON body sent to [markNotificationsRead].
  ///
  /// Exposed so callers building NIP-98 auth headers can hash the exact
  /// bytes that will land in the POST body — otherwise the auth event's
  /// `payload` tag drifts from the request body and the server rejects
  /// with `payload hash mismatch`.
  ///
  /// Passing `null` (or omitting [notificationIds]) marks all of the
  /// user's unread notifications as read, per the funnelcake docs.
  static String buildMarkNotificationsReadBody({
    List<String>? notificationIds,
  }) => jsonEncode({'notification_ids': ?notificationIds});

  /// Fetches videos by a specific author.
  ///
  /// [pubkey] is the author's public key (hex format).
  /// [limit] is the maximum number of videos to return (defaults to 50).
  /// [offset] is an optional pagination offset.
  /// [before] is an optional Unix timestamp cursor for pagination.
  ///
  /// Returns a [VideosByAuthorResponse] containing a list of [VideoStats]
  /// and an optional `totalCount` parsed from the `X-Total-Count` response
  /// header.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeNotFoundException] if the author is not found.
  /// - [FunnelcakeApiException] if the request fails with a non-success status.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors, such as an answer with no list.
  Future<VideosByAuthorResponse> getVideosByAuthor({
    required String pubkey,
    int limit = 50,
    int? offset,
    int? before,
    bool compact = false,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (pubkey.isEmpty) {
      throw const FunnelcakeException('Pubkey cannot be empty');
    }

    final queryParams = _videoQueryParameters({'limit': limit.toString()});
    if (offset != null) {
      queryParams['offset'] = offset.toString();
    }
    if (before != null) {
      queryParams['before'] = before.toString();
    }
    if (compact) {
      queryParams['view'] = 'compact';
    }

    final uri = Uri.parse(
      '$_baseUrl/api/users/$pubkey/videos',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final (:items, :hasMore, :nextCursor) = _unwrapListResponse(
          jsonDecode(response.body),
          // An empty page ends the author's list, so a bad answer must not pass
          // for one.
          requireValidPage: true,
        );

        final rows = items
            .map((v) => VideoStats.fromJson(v as Map<String, dynamic>))
            .toList();
        final signedTimes = rows.map((v) => v.eventCreatedAt).nonNulls;

        // totalCount comes solely from the X-Total-Count response header.
        // It is null when the header is absent — the envelope pagination object
        // does not carry a total count. hasMore and nextOffset (via nextCursor)
        // do come from the envelope when the v2 shape is used.
        final totalCountHeader = response.headers['x-total-count'];
        final totalCount = totalCountHeader != null
            ? int.tryParse(totalCountHeader)
            : null;

        return VideosByAuthorResponse(
          videos: rows
              .where((v) => v.id.isNotEmpty && v.videoUrl.isNotEmpty)
              .toList(),
          totalCount: totalCount,
          nextOffset: _parseIntPageToken(nextCursor),
          hasMore: hasMore,
          rowCount: rows.length,
          oldestCreatedAt: signedTimes.isEmpty
              ? null
              : signedTimes.reduce(math.min),
        );
      } else if (response.statusCode == 404) {
        throw FunnelcakeNotFoundException(
          resource: 'Author videos',
          url: uri.toString(),
        );
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch author videos',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch author videos: $e', cause: e);
    }
  }

  /// Returns the owner's last complete UTC week of engagement.
  ///
  /// The index pages by ascending hex author, with an exclusive cursor. Seek
  /// immediately before [pubkey] and request only one candidate. A missing
  /// or hidden creator can yield a different row, which must be discarded.
  Future<CreatorWeek?> getCreatorWeek({
    required String pubkey,
    required DateTime now,
  }) async {
    if (!isAvailable) throw const FunnelcakeNotConfiguredException();
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(pubkey)) return null;
    final utc = now.toUtc();
    final end = DateTime.utc(utc.year, utc.month, utc.day - utc.weekday + 1);
    final start = end.subtract(const Duration(days: 7));
    String midnight(DateTime date) =>
        date.toIso8601String().replaceFirst('.000Z', 'Z');
    final key = BigInt.parse(pubkey, radix: 16);
    final uri = Uri.parse('$_baseUrl/api/awards/creator-period-stats').replace(
      queryParameters: {
        'start': midnight(start),
        'end': midnight(end),
        'limit': '1',
        if (key > BigInt.zero)
          'after': (key - BigInt.one).toRadixString(16).padLeft(64, '0'),
      },
    );
    final response = await _get(uri);
    if (response.statusCode != 200) return null;
    final body = jsonDecode(response.body);
    if (body
        case {
          'start': final String from,
          'end': final String until,
          'entries': [
            {
              'pubkey': final String owner,
              'views': final int views,
              'unique_viewers': final int viewers,
              'loops': final num loops,
              'reactions': final int reactors,
              'comments': final int commenters,
              'reposts': final int reposters,
            },
          ],
        }
        when owner == pubkey &&
            from == midnight(start) &&
            until == midnight(end) &&
            views >= 0 &&
            viewers >= 0 &&
            loops.isFinite &&
            loops >= 0 &&
            reactors >= 0 &&
            commenters >= 0 &&
            reposters >= 0) {
      return CreatorWeek(
        start: start,
        views: views,
        viewers: viewers,
        loops: loops.toDouble(),
        reactors: reactors,
        commenters: commenters,
        reposters: reposters,
      );
    }
    return null;
  }

  /// Fetches the counters of every public video by [pubkey] in one request,
  /// newest first.
  ///
  /// The response carries no media, so it stays small for creators with
  /// hundreds of videos. Use [getVideosByAuthor] to show the videos.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeException] if the pubkey is empty.
  /// - [FunnelcakeNotFoundException] if the server has no such endpoint yet.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<UserVideoStatsResponse> getUserVideoStats({
    required String pubkey,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (pubkey.isEmpty) {
      throw const FunnelcakeException('Pubkey cannot be empty');
    }

    final uri = Uri.parse('$_baseUrl/api/users/$pubkey/video-stats');

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        return UserVideoStatsResponse(
          videos: (body['videos'] as List<dynamic>)
              .map((v) => UserVideoStats.fromJson(v as Map<String, dynamic>))
              .where((v) => v.id.isNotEmpty)
              .toList(),
          hasMore: body['has_more'] == true,
        );
      } else if (response.statusCode == 404) {
        throw FunnelcakeNotFoundException(
          resource: 'User video stats',
          url: uri.toString(),
        );
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch user video stats',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException(
        'Failed to fetch user video stats: $e',
        cause: e,
      );
    }
  }

  /// Fetches the videos [pubkey] pinned to their profile, in pin order.
  ///
  /// Returns the creator's pinned coordinates together with the videos that
  /// resolve; a creator without a pin list gets two empty lists.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeNotFoundException] if the server does not serve the route.
  /// - [FunnelcakeApiException] if the request fails with a non-success status.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<PinnedVideosResponse> getPinnedVideosByAuthor({
    required String pubkey,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (pubkey.isEmpty) {
      throw const FunnelcakeException('Pubkey cannot be empty');
    }

    final uri = Uri.parse(
      '$_baseUrl/api/users/$pubkey/pinned-videos',
    ).replace(queryParameters: _videoQueryParameters({}));

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final coordinates = (body['coordinates'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .toList();
        final videos = (body['videos'] as List<dynamic>? ?? const [])
            .map((v) => VideoStats.fromJson(v as Map<String, dynamic>))
            .where((v) => v.id.isNotEmpty && v.videoUrl.isNotEmpty)
            .toList();
        return PinnedVideosResponse(coordinates: coordinates, videos: videos);
      } else if (response.statusCode == 404) {
        throw FunnelcakeNotFoundException(
          resource: 'Pinned videos',
          url: uri.toString(),
        );
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch pinned videos',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch pinned videos: $e', cause: e);
    }
  }

  /// Fetches trending videos sorted by engagement score.
  ///
  /// [limit] is the maximum number of videos to return (defaults to 50).
  /// [before] is an optional Unix timestamp cursor for pagination.
  ///
  /// Returns a list of [VideoStats] objects sorted by trending score.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeApiException] if the request fails with a non-success status.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<List<VideoStats>> getTrendingVideos({
    int limit = 50,
    int? before,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final queryParams = _videoQueryParameters({
      'sort': 'trending',
      'limit': limit.toString(),
    });
    if (before != null) {
      queryParams['before'] = before.toString();
    }

    final uri = Uri.parse(
      '$_baseUrl/api/videos',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final (:items, hasMore: _, nextCursor: _) = _unwrapListResponse(
          jsonDecode(response.body),
        );

        return items
            .map((v) => VideoStats.fromJson(v as Map<String, dynamic>))
            .where((v) => v.id.isNotEmpty && v.videoUrl.isNotEmpty)
            .toList();
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch trending videos',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch trending videos: $e');
    }
  }

  /// Fetches recent videos sorted by original publication time (newest first).
  ///
  /// Funnelcake preserves `published_at` across addressable-event edits, so a
  /// thumbnail or metadata revision does not move an old video back to the
  /// head of the New feed.
  ///
  /// [limit] is the maximum number of videos to return (defaults to 50).
  /// [before] is an optional Unix timestamp cursor for pagination.
  ///
  /// Returns a list of [VideoStats] objects sorted by publication recency.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeApiException] if the request fails with a non-success status.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<List<VideoStats>> getRecentVideos({
    int limit = 50,
    int? before,
  }) async {
    final response = await getRecentVideosPage(limit: limit, before: before);
    return response.videos;
  }

  /// Fetches recent videos sorted by original publication time, preserving how
  /// many rows the server actually returned and the server's opaque cursor.
  ///
  /// Prefer this over [getRecentVideos] when paginating: [getRecentVideos]
  /// drops malformed rows, so its length cannot distinguish "the source ran
  /// out" from "one row was unusable".
  ///
  /// When [newCreatorsOnly] is true, the server returns only videos from
  /// creators whose first video on Divine is at most 30 days old, at most
  /// three per creator. That feed has no relay equivalent.
  ///
  /// Throws the same exceptions as [getRecentVideos].
  Future<RecentVideosResponse> getRecentVideosPage({
    int limit = 50,
    int? before,
    String? cursor,
    bool newCreatorsOnly = false,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final queryParams = _videoQueryParameters({
      'sort': 'published',
      'limit': limit.toString(),
      if (newCreatorsOnly) 'creators': 'new',
    });
    if (before != null) {
      queryParams['before'] = before.toString();
    }
    if (cursor != null) {
      queryParams['cursor'] = cursor;
    }

    final uri = Uri.parse(
      '$_baseUrl/api/v2/videos',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final (:items, :hasMore, :nextCursor) = _unwrapListResponse(
          jsonDecode(response.body),
        );

        final parsed = items
            .map((v) => VideoStats.fromJson(v as Map<String, dynamic>))
            .toList();
        final playable = <VideoStats>[];
        final rawVideoKeys = <String>{};
        final rejectedRawVideos =
            <({String id, String feedDedupKey, int? createdAt})>[];
        int? newestRawPublication;
        for (final stats in parsed) {
          final video = stats.toVideoEvent();
          if (video.id.isNotEmpty) {
            rawVideoKeys.add(video.id.toLowerCase());
          }
          final dedupKey = video.feedDedupKey;
          if (dedupKey.isNotEmpty) {
            rawVideoKeys.add(dedupKey);
          }
          final publication = stats.publishedAt ?? stats.eventCreatedAt;
          if (publication != null &&
              (newestRawPublication == null ||
                  publication > newestRawPublication)) {
            newestRawPublication = publication;
          }
          if (stats.id.isNotEmpty && stats.videoUrl.isNotEmpty) {
            playable.add(stats);
          } else if (video.id.isNotEmpty || dedupKey.isNotEmpty) {
            rejectedRawVideos.add((
              id: video.id.toLowerCase(),
              feedDedupKey: dedupKey,
              createdAt: stats.eventCreatedAt ?? stats.publishedAt,
            ));
          }
        }

        return RecentVideosResponse(
          videos: playable,
          serverItemCount: items.length,
          hasMore: hasMore,
          nextCursor: nextCursor,
          rawVideoKeys: rawVideoKeys,
          rejectedRawVideos: rejectedRawVideos,
          newestRawPublication: newestRawPublication,
        );
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch recent videos',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch recent videos: $e');
    }
  }

  /// Fetches videos sorted by 24-hour CDN view count with NO age decay.
  ///
  /// Surfaces what people are looking at right now — including classic
  /// Vines getting current attention. Backed by Funnelcake's
  /// `?sort=watching` mode (see funnelcake#305 + funnelcake#307).
  ///
  /// [limit] is the maximum number of videos to return (defaults to 50).
  /// [before] is an optional Unix timestamp cursor for pagination.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeApiException] if the request fails with a non-success status.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<List<VideoStats>> getWatchingVideos({
    int limit = 50,
    int? before,
  }) async {
    final response = await getWatchingVideosPage(limit: limit, before: before);
    return response.videos;
  }

  /// Fetches videos sorted by 24-hour CDN view count with NO age decay,
  /// returning pagination metadata when the v2 envelope is available.
  Future<WatchingVideosResponse> getWatchingVideosPage({
    int limit = 50,
    int? before,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final queryParams = _videoQueryParameters({
      'sort': 'watching',
      'limit': limit.toString(),
    });
    if (before != null) {
      queryParams['before'] = before.toString();
    }

    final uri = Uri.parse(
      '$_baseUrl/api/videos',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final (:items, :hasMore, :nextCursor) = _unwrapListResponse(
          jsonDecode(response.body),
        );

        final videos = items
            .map((v) => VideoStats.fromJson(v as Map<String, dynamic>))
            .where((v) => v.id.isNotEmpty && v.videoUrl.isNotEmpty)
            .toList();

        return WatchingVideosResponse(
          videos: videos,
          nextCursor: _parseIntPageToken(nextCursor),
          hasMore: hasMore,
        );
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch watching videos',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch watching videos: $e');
    }
  }

  /// Fetches the v2 popular feed filtered to native Divine or classic Vine
  /// imports.
  ///
  /// Native mode maps to `sort=popular&period=now&exclude_platform=vine`;
  /// classic mode maps to `sort=popular&period=month&platform=vine`.
  /// Callers that need a strict platform-only page should continue paging on
  /// the raw response cursor and apply any client-side filtering themselves.
  Future<List<VideoStats>> getV2PopularVideos({
    required PopularVideosVariant variant,
    int limit = 50,
    int? before,
    List<String> preferredLanguages = const [],
    String? viewerCountry,
  }) async {
    final response = await getV2PopularVideosPage(
      variant: variant,
      limit: limit,
      before: before,
      preferredLanguages: preferredLanguages,
      viewerCountry: viewerCountry,
    );
    return response.videos;
  }

  /// Fetches the v2 popular feed filtered to native Divine or classic Vine
  /// imports, preserving the server's opaque pagination metadata.
  Future<V2PopularVideosResponse> getV2PopularVideosPage({
    required PopularVideosVariant variant,
    int limit = 50,
    String? cursor,
    int? before,
    List<String> preferredLanguages = const [],
    String? viewerCountry,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final queryParams = _videoQueryParameters({
      'sort': 'popular',
      'period': variant == PopularVideosVariant.classic ? 'month' : 'now',
      'limit': limit.toString(),
    });
    if (variant == PopularVideosVariant.classic) {
      queryParams['platform'] = 'vine';
    } else {
      queryParams['exclude_platform'] = 'vine';
    }
    if (cursor != null) {
      queryParams['cursor'] = cursor;
    } else if (before != null) {
      queryParams['before'] = before.toString();
    }
    _addViewerPreferenceQueryParameters(
      queryParams,
      preferredLanguages: preferredLanguages,
      viewerCountry: viewerCountry,
    );

    final uri = Uri.parse(
      '$_baseUrl/api/v2/videos',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final (:items, :hasMore, :nextCursor) = _unwrapListResponse(
          jsonDecode(response.body),
        );

        final videos = items
            .map((v) => VideoStats.fromJson(v as Map<String, dynamic>))
            .where((v) => v.id.isNotEmpty && v.videoUrl.isNotEmpty)
            .toList();

        return V2PopularVideosResponse(
          videos: videos,
          nextCursor: nextCursor,
          hasMore: hasMore,
        );
      }

      throw FunnelcakeApiException(
        message: 'Failed to fetch v2 popular videos',
        statusCode: response.statusCode,
        url: uri.toString(),
      );
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch v2 popular videos: $e');
    }
  }

  /// Fetches the currently renderable featured hashtag tabs.
  ///
  /// The response never carries the configured hashtag — each tab exposes
  /// only an opaque [FeaturedTabConfig.id] used for fetching and analytics.
  /// The server normally returns only enabled, in-window tabs that have
  /// content, but callers must still apply their own eligibility checks.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeApiException] if the request fails with a non-success status.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<FeaturedTabsResponse> getFeaturedTabs() async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final uri = Uri.parse('$_baseUrl/api/featured-tabs');

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) {
          throw const FunnelcakeException(
            'Unexpected featured tabs response shape',
          );
        }
        return FeaturedTabsResponse.fromJson(decoded);
      }

      throw FunnelcakeApiException(
        message: 'Failed to fetch featured tabs',
        statusCode: response.statusCode,
        url: uri.toString(),
      );
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch featured tabs: $e');
    }
  }

  /// Fetches one page of videos for the featured tab identified by [id].
  ///
  /// Results arrive curated-first then approved newest-first; the returned
  /// order is authoritative and callers must not re-sort or re-filter it.
  /// A well-formed id for a retired or out-of-window tab returns an empty
  /// page rather than a 404.
  ///
  /// [limit] is clamped by the server to 1-100 and defaults to 25.
  /// [cursor] is the opaque cursor from a previous page.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeApiException] if the request fails with a non-success status.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<FeaturedTabVideosResponse> getFeaturedTabVideos({
    required String id,
    int limit = 25,
    String? cursor,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final queryParams = _videoQueryParameters({'limit': limit.toString()});
    if (cursor != null && cursor.isNotEmpty) {
      queryParams['cursor'] = cursor;
    }

    final uri = Uri.parse(
      '$_baseUrl/api/featured-tabs/${Uri.encodeComponent(id)}/videos',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final (:items, :hasMore, :nextCursor) = _unwrapListResponse(
          jsonDecode(response.body),
        );

        final videos = items
            .whereType<Map<String, dynamic>>()
            .map(VideoStats.fromJson)
            .where((v) => v.id.isNotEmpty && v.videoUrl.isNotEmpty)
            .toList();

        return FeaturedTabVideosResponse(
          videos: videos,
          nextCursor: nextCursor,
          hasMore: hasMore,
        );
      }

      throw FunnelcakeApiException(
        message: 'Failed to fetch featured tab videos',
        statusCode: response.statusCode,
        url: uri.toString(),
      );
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch featured tab videos: $e');
    }
  }

  /// Fetches the top videos for a given leaderboard time window.
  ///
  /// Backed by funnelcake's `/api/leaderboard/videos?period=…` endpoint
  /// (see api.divine.video/docs/llm-guide → Leaderboards). Items are ranked
  /// server-side by views/loops within the window. Results are sorted by
  /// rank, not by `created_at` — the caller should not re-sort.
  ///
  /// Endpoint uses a `{period, entries}` envelope rather than the standard
  /// `{data, pagination}` shape, so `_unwrapListResponse` does not apply.
  ///
  /// [period] is the time window: day / week / month / alltime.
  /// [limit] is the maximum number of videos to return (defaults to 50).
  /// [offset] is the optional offset for pagination (in items, not timestamps).
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeApiException] if the request fails with a non-success status.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<List<VideoStats>> getLeaderboardVideos({
    required LeaderboardPeriod period,
    int limit = 50,
    int? offset,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final queryParams = <String, String>{
      'period': period.wireValue,
      'limit': limit.toString(),
    };
    if (offset != null) {
      queryParams['offset'] = offset.toString();
    }

    final uri = Uri.parse(
      '$_baseUrl/api/leaderboard/videos',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) {
          return const [];
        }
        final entries = decoded['entries'];
        if (entries is! List) {
          return const [];
        }
        return entries
            .whereType<Map<String, dynamic>>()
            .map(VideoStats.fromJson)
            .where((v) => v.id.isNotEmpty && v.videoUrl.isNotEmpty)
            .toList();
      }

      throw FunnelcakeApiException(
        message: 'Failed to fetch leaderboard videos',
        statusCode: response.statusCode,
        url: uri.toString(),
      );
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch leaderboard videos: $e');
    }
  }

  /// Fetches top creators from the pre-aggregated `/api/users/top` ranking.
  ///
  /// [limit] is the maximum number of creators to return (1-100, default 20).
  /// [platform] optionally filters by origin platform (for example `'vine'`).
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeApiException] if the request fails with a non-success status.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<List<TopCreator>> getTopCreators({
    int limit = 20,
    String? platform,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final queryParams = <String, String>{
      'limit': limit.clamp(1, 100).toString(),
    };
    final trimmedPlatform = platform?.trim();
    if (trimmedPlatform != null && trimmedPlatform.isNotEmpty) {
      queryParams['platform'] = trimmedPlatform;
    }

    final uri = Uri.parse(
      '$_baseUrl/api/users/top',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final items = switch (decoded) {
          final List<dynamic> list => list,
          {'users': final List<dynamic> list} => list,
          {'creators': final List<dynamic> list} => list,
          _ => const <dynamic>[],
        };
        return items
            .whereType<Map<String, dynamic>>()
            .map(TopCreator.fromJson)
            .where((c) => c.pubkey.isNotEmpty)
            .toList();
      }

      throw FunnelcakeApiException(
        message: 'Failed to fetch top creators',
        statusCode: response.statusCode,
        url: uri.toString(),
      );
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch top creators: $e');
    }
  }

  /// Fetches the home feed for a specific user.
  ///
  /// Returns videos from accounts the user follows, with cursor-based
  /// pagination.
  ///
  /// [pubkey] is the user's public key (hex format).
  /// [limit] is the maximum number of videos to return (defaults to 50).
  /// [sort] is the sort order ('recent' or 'trending', defaults to 'recent').
  /// [before] is an optional Unix timestamp cursor for pagination.
  ///
  /// Returns a [HomeFeedResponse] containing videos and pagination info.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeNotFoundException] if the user's feed is not found.
  /// - [FunnelcakeApiException] if the request fails with a non-success status.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<HomeFeedResponse> getHomeFeed({
    required String pubkey,
    int limit = 50,
    String sort = 'recent',
    int? before,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (pubkey.isEmpty) {
      throw const FunnelcakeException('Pubkey cannot be empty');
    }

    final queryParams = <String, String>{
      'limit': limit.toString(),
      'sort': sort,
    };
    if (before != null) {
      queryParams['before'] = before.toString();
    }

    final uri = Uri.parse(
      '$_baseUrl/api/users/$pubkey/feed',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final raw = jsonDecode(response.body) as Map<String, dynamic>;

        // Tolerate both the legacy shape `{"videos": [...]}` and the
        // post-funnelcake#238 envelope `{"data": [...], "pagination": {...}}`.
        final videosData =
            (raw['videos'] as List<dynamic>?) ??
            (raw['data'] as List<dynamic>?) ??
            <dynamic>[];
        final videos = videosData
            .map((v) => VideoStats.fromJson(v as Map<String, dynamic>))
            .where((v) => v.id.isNotEmpty && v.videoUrl.isNotEmpty)
            .toList();

        // Pagination metadata may be at top level or under `pagination`.
        final pagination = raw['pagination'] as Map<String, dynamic>?;
        final rawCursor = raw['next_cursor'] ?? pagination?['next_cursor'];
        final nextCursor = switch (rawCursor) {
          final int value => value,
          final String value => int.tryParse(value),
          _ => null,
        };
        final hasMore =
            raw['has_more'] as bool? ??
            pagination?['has_more'] as bool? ??
            false;

        return HomeFeedResponse(
          videos: videos,
          nextCursor: nextCursor,
          hasMore: hasMore,
          rawBody: before == null ? response.body : null,
        );
      } else if (response.statusCode == 404) {
        throw FunnelcakeNotFoundException(
          resource: 'Home feed',
          url: uri.toString(),
        );
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch home feed',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch home feed: $e');
    }
  }

  /// Public videos from at most 200 authors, with moderation labels included.
  /// Larger holder sets are split by the repository before calling this API.
  /// JSON POST keeps full author chunks out of the request URL. The backend
  /// must support this route before callers ship; there is no GET fallback.
  ///
  /// Set [requireValidPage] when a malformed page must be distinguished
  /// from a valid empty page, for example when computing catalog totals.
  Future<RecentVideosResponse> getVideosByAuthors({
    required List<String> authors,
    int limit = 50,
    int offset = 0,
    int? before,
    String? cursor,
    String sort = 'recent',
    bool requireValidPage = false,
  }) async {
    if (!isAvailable) throw const FunnelcakeNotConfiguredException();
    if (authors.isEmpty || authors.length > 200) {
      throw const FunnelcakeException('Expected 1 to 200 authors');
    }
    final body = <String, Object>{
      ..._videoQueryParameters(const {}),
      'authors': authors,
      'sort': sort,
      'limit': limit,
      'offset': offset,
      'before': ?before,
      'cursor': ?cursor,
    };
    final uri = Uri.parse('$_baseUrl/api/v2/videos/by-authors');
    try {
      final response = await _post(uri, body: body, retryRead: true);
      if (response.statusCode != 200) {
        throw FunnelcakeApiException(
          message: 'Failed to fetch videos by authors',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
      final (:items, :hasMore, :nextCursor) = _unwrapListResponse(
        jsonDecode(response.body),
        requireValidPage: requireValidPage,
      );
      return RecentVideosResponse(
        videos: items
            .map(
              (item) => VideoStats.fromJson(
                item as Map<String, dynamic>,
                preferServerPublishedAt: sort == 'published',
              ),
            )
            .where((video) => video.id.isNotEmpty && video.videoUrl.isNotEmpty)
            .toList(),
        serverItemCount: items.length,
        hasMore: hasMore,
        nextCursor: nextCursor,
      );
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (error) {
      throw FunnelcakeException(
        'Failed to fetch videos by authors: $error',
        cause: error,
      );
    }
  }

  /// Locally indexed accepted holders from the first bounded award page.
  ///
  /// This is a fast preview only. Callers must reconcile with relays for the
  /// complete federated holder set before treating the result as final.
  Future<List<String>> getBadgeHolderPreview({
    required String creatorPubkey,
    required String dTag,
  }) async {
    if (!isAvailable) throw const FunnelcakeNotConfiguredException();
    final uri = Uri.parse(
      '$_baseUrl/api/badges/${Uri.encodeComponent(creatorPubkey)}/${Uri.encodeComponent(dTag)}/holders',
    ).replace(queryParameters: {'limit': '10'});
    try {
      final response = await _get(uri);
      if (response.statusCode != 200) {
        throw FunnelcakeApiException(
          message: 'Failed to fetch badge holder preview',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final holders = data['holders'] as List<dynamic>;
      // Copy eagerly: a lazy cast would throw a malformed holder at the
      // caller's iteration, outside this method's error translation.
      return List<String>.from(holders);
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (error) {
      throw FunnelcakeException('Failed to fetch badge holder preview: $error');
    }
  }

  /// Fetches active and archived creators with server-side safety rules.
  /// [cursor] is opaque; the client never interprets or increments it.
  /// [requestHeaders] may authenticate this request's exact final GET URI.
  /// It runs before each transport attempt, allowing account retirement checks.
  /// [isCurrent] rejects retired work immediately before signing and dispatch.
  /// Without authentication the server returns its safe public ranking.
  Future<FollowSuggestionsPage> getFollowSuggestions({
    required String pubkey,
    int limit = 20,
    String? cursor,
    String contentSafety = 'default',
    Future<Map<String, String>> Function(Uri)? requestHeaders,
    bool Function()? isCurrent,
  }) async {
    if (!isAvailable) throw const FunnelcakeNotConfiguredException();
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(pubkey)) {
      throw ArgumentError.value(pubkey, 'pubkey', 'Expected a full hex key');
    }
    final uri = Uri.parse('$_baseUrl/api/users/$pubkey/follow-suggestions')
        .replace(
          queryParameters: {
            'limit': limit.clamp(1, 50).toString(),
            'content_safety': contentSafety,
            'policy_version': '2',
            'cursor': ?cursor,
          },
        );
    var active = true;
    try {
      // A policy refusal must invalidate every discovery surface immediately.
      // Retrying here could hide it behind a later successful response.
      final response = await _retryRead(
        uri,
        () async {
          void requireCurrent() {
            if (!active || _isDisposed || isCurrent?.call() == false) {
              throw const FunnelcakeException(
                'People suggestions request retired',
              );
            }
          }

          requireCurrent();
          final Map<String, String>? headers;
          try {
            headers = await requestHeaders?.call(uri);
          } finally {
            requireCurrent();
          }
          return _httpClient.get(
            uri,
            headers: {
              'Accept': 'application/json',
              ...buildDivineClientHeaders(appVersion: _appVersion),
              ...?headers,
            },
          );
        },
        terminalStatusCodes: const {503},
      );
      if (response.statusCode != 200) {
        throw FunnelcakeApiException(
          message: 'Failed to load follow suggestions',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
      // Any completed response without the current policy is a refusal,
      // including a body that is not a JSON object.
      Object? body;
      try {
        body = jsonDecode(response.body);
      } on FormatException {
        body = null;
      }
      if (body is! Map<String, dynamic> || body['policy_version'] != 2) {
        throw FunnelcakeApiException(
          message: 'Required people discovery policy unavailable',
          statusCode: 503,
          url: uri.toString(),
        );
      }
      return FollowSuggestionsPage.fromJson(body);
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (error) {
      throw FunnelcakeException('Failed to load follow suggestions: $error');
    } finally {
      // A timed-out signer can still complete.
      // Never dispatch that late request.
      active = false;
    }
  }

  /// Searches for user profiles by query string.
  ///
  /// [query] is the search term to look for in profile names, display names,
  /// and NIP-05 identifiers.
  /// [limit] is the maximum number of profiles to return (defaults to 50).
  /// [offset] is the number of results to skip for pagination.
  /// [sortBy] optionally sorts results server-side (e.g., 'followers').
  /// [hasVideos] when true, filters to only users who have published videos.
  ///
  /// Returns a list of [ProfileSearchResult] objects.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeException] if the query is empty.
  /// - [FunnelcakeApiException] if the request fails with a non-success status.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<List<ProfileSearchResult>> searchProfiles({
    required String query,
    int limit = 50,
    int offset = 0,
    String? sortBy,
    bool hasVideos = false,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) {
      throw const FunnelcakeException('Search query cannot be empty');
    }

    final queryParams = <String, String>{
      'q': trimmedQuery,
      'limit': limit.toString(),
    };
    if (offset > 0) {
      queryParams['offset'] = offset.toString();
    }
    if (sortBy != null) {
      queryParams['sort_by'] = sortBy;
    }
    if (hasVideos) {
      queryParams['has_videos'] = 'true';
    }

    final uri = Uri.parse(
      '$_baseUrl/api/search/profiles',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final (:items, hasMore: _, nextCursor: _) = _unwrapListResponse(
          jsonDecode(response.body),
        );

        return items
            .map((p) => ProfileSearchResult.fromJson(p as Map<String, dynamic>))
            .where((p) => p.pubkey.isNotEmpty)
            .toList();
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to search profiles',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to search profiles: $e');
    }
  }

  /// Fetches confirmed collaborator videos for a user.
  ///
  /// This endpoint is the canonical confirmed collaborator read path. It is not
  /// a raw Nostr p-tag mention search; pending/unconfirmed collaborator tags
  /// should not be surfaced as profile collabs by callers.
  ///
  /// [pubkey] is the confirmed collaborator's public key (hex format).
  /// [limit] is the maximum number of videos to return
  /// (defaults to 50).
  /// [offset] is how many of the server's rows to skip, newest first.
  ///
  /// Returns the page and the offset of the next one, which is null on the
  /// last page. The offset counts rows left out here for a missing id or URL.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is
  ///   not configured.
  /// - [FunnelcakeNotFoundException] if no collabs found.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] on timeout.
  /// - [FunnelcakeException] for other errors.
  Future<({List<VideoStats> videos, int? nextOffset})> getCollabVideos({
    required String pubkey,
    int limit = 50,
    int offset = 0,
    bool compact = false,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (pubkey.isEmpty) {
      throw const FunnelcakeException('Pubkey cannot be empty');
    }

    final queryParams = _videoQueryParameters({
      'limit': limit.toString(),
      if (offset > 0) 'offset': offset.toString(),
      if (compact) 'view': 'compact',
    });

    final uri = Uri.parse(
      '$_baseUrl/api/users/$pubkey/collabs',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final (:items, :hasMore, nextCursor: _) = _unwrapListResponse(
          jsonDecode(response.body),
        );

        return (
          videos: items
              .map((v) => VideoStats.fromJson(v as Map<String, dynamic>))
              .where((v) => v.id.isNotEmpty && v.videoUrl.isNotEmpty)
              .toList(),
          nextOffset: hasMore ?? items.length >= limit
              ? offset + items.length
              : null,
        );
      } else if (response.statusCode == 404) {
        throw FunnelcakeNotFoundException(
          resource: 'Collab videos',
          url: uri.toString(),
        );
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch collab videos',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch collab videos: $e');
    }
  }

  /// Searches for hashtags matching the query.
  ///
  /// [query] is the search term to match against hashtag names.
  /// When null or empty, returns popular hashtags without filtering.
  /// [limit] is the maximum number of hashtags to return (defaults to 20).
  ///
  /// Returns a list of hashtag name strings sorted by popularity/trending.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeApiException] if the request fails with a non-success status.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<List<String>> searchHashtags({
    String? query,
    int limit = 20,
    int offset = 0,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final queryParams = <String, String>{
      'limit': limit.toString(),
      if (offset > 0) 'offset': offset.toString(),
      if (query != null && query.isNotEmpty) 'q': query,
    };

    final uri = Uri.parse(
      '$_baseUrl/api/hashtags/trending',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final (:items, hasMore: _, nextCursor: _) = _unwrapListResponse(
          jsonDecode(response.body),
        );

        // Both branches go through HashtagSearchResult so a bare-string item
        // gets the same UTF-16 normalization as a mapped one — these tags end
        // up as chip labels, and a lone surrogate throws out of Flutter's
        // paragraph builder.
        return items
            .map((item) {
              if (item is Map<String, dynamic>) {
                return HashtagSearchResult.fromJson(item).tag;
              }
              return HashtagSearchResult(tag: item.toString()).tag;
            })
            .where((tag) => tag.isNotEmpty)
            .toList();
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to search hashtags',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to search hashtags: $e');
    }
  }

  /// Fetches videos sorted by loop count (highest first).
  ///
  /// [limit] is the maximum number of videos to return (defaults to 50).
  /// [before] is an optional Unix timestamp cursor for pagination.
  ///
  /// Returns a list of [VideoStats] objects sorted by loop count.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<List<VideoStats>> getVideosByLoops({
    int limit = 50,
    int? before,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final queryParams = _videoQueryParameters({
      'sort': 'loops',
      'limit': limit.toString(),
    });
    if (before != null) {
      queryParams['before'] = before.toString();
    }

    final uri = Uri.parse(
      '$_baseUrl/api/videos',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final (:items, hasMore: _, nextCursor: _) = _unwrapListResponse(
          jsonDecode(response.body),
        );

        return items
            .map((v) => VideoStats.fromJson(v as Map<String, dynamic>))
            .where((v) => v.id.isNotEmpty && v.videoUrl.isNotEmpty)
            .toList();
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch videos by loops',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch videos by loops: $e');
    }
  }

  /// Fetches a ranked hashtag page with its opaque continuation cursor.
  ///
  /// [cursor] is the previous page's `nextCursor`; omit it for the first page.
  /// A null `nextCursor` means there is no next page. The cursor comes from
  /// Funnelcake and survives client-side row filtering.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeException] if [hashtag] is empty or just `#`.
  /// - [FunnelcakeApiException] if the server returns a non-200 status.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<({List<VideoStats> videos, String? nextCursor})>
  getVideosByHashtagPage({
    required String hashtag,
    int limit = 50,
    String? cursor,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final normalizedTag = hashtag.replaceFirst('#', '').toLowerCase();
    if (normalizedTag.isEmpty) {
      throw const FunnelcakeException('Hashtag cannot be empty');
    }

    final queryParams = _videoQueryParameters({
      'tag': normalizedTag,
      'sort': 'trending',
      'limit': limit.toString(),
      'cursor': ?cursor,
    });

    final uri = Uri.parse(
      '$_baseUrl/api/v2/videos',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final (:items, :hasMore, :nextCursor) = _unwrapListResponse(
          jsonDecode(response.body),
        );

        final videos = items
            .map((v) => VideoStats.fromJson(v as Map<String, dynamic>))
            .where((v) => v.id.isNotEmpty && v.videoUrl.isNotEmpty)
            .toList();
        return (
          videos: videos,
          nextCursor: hasMore == false ? null : nextCursor,
        );
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch videos by hashtag',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch videos by hashtag: $e');
    }
  }

  /// Fetches classic/all-time-popular videos for a hashtag.
  ///
  /// Uses `sort=loops` to surface classic vines and high-engagement
  /// content sorted by all-time loop count.
  ///
  /// [hashtag] is the hashtag to filter by (without `#` prefix).
  /// [limit] is the maximum number of videos to return (defaults to 50).
  ///
  /// Returns a list of [VideoStats] objects sorted by loop count.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeException] if the hashtag is empty.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<List<VideoStats>> getClassicVideosByHashtag({
    required String hashtag,
    int limit = 50,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final normalizedTag = hashtag.replaceFirst('#', '').toLowerCase();
    if (normalizedTag.isEmpty) {
      throw const FunnelcakeException('Hashtag cannot be empty');
    }

    final uri = Uri.parse('$_baseUrl/api/videos').replace(
      queryParameters: _videoQueryParameters({
        'tag': normalizedTag,
        'sort': 'loops',
        'limit': limit.toString(),
      }),
    );

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final (:items, hasMore: _, nextCursor: _) = _unwrapListResponse(
          jsonDecode(response.body),
        );

        return items
            .map((v) => VideoStats.fromJson(v as Map<String, dynamic>))
            .where((v) => v.id.isNotEmpty && v.videoUrl.isNotEmpty)
            .toList();
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch classic videos by hashtag',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException(
        'Failed to fetch classic videos by hashtag: $e',
      );
    }
  }

  /// Searches videos by text query.
  ///
  /// [query] is the search term.
  /// [limit] is the maximum number of videos to return (defaults to 50).
  /// [sort] is the API sort order: `'trending'`, `'loops'`,
  /// `'engagement'`, `'recent'`, or `'published'`.
  ///
  /// Returns a list of [VideoStats] matching the query.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeException] if the query is empty.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<VideoSearchResponse> searchVideos({
    required String query,
    int limit = 50,
    int offset = 0,
    String sort = 'trending',
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) {
      throw const FunnelcakeException('Search query cannot be empty');
    }

    final queryParams = _videoQueryParameters({
      'q': trimmedQuery,
      'limit': limit.toString(),
      'sort': sort,
      'type': 'video',
    });
    if (offset > 0) {
      queryParams['cursor'] = 'o:$offset';
    }

    final uri = Uri.parse(
      '$_baseUrl/api/v2/search',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final (:items, :hasMore, nextCursor: _) = _unwrapListResponse(
          jsonDecode(response.body),
        );

        final videos = items
            .map((v) => VideoStats.fromJson(v as Map<String, dynamic>))
            .where((v) => v.id.isNotEmpty && v.videoUrl.isNotEmpty)
            .toList();

        final totalCount =
            int.tryParse(response.headers['x-total-count'] ?? '') ??
            offset + videos.length;

        return VideoSearchResponse(
          videos: videos,
          totalCount: totalCount,
          hasMore: hasMore ?? false,
        );
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to search videos',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to search videos: $e');
    }
  }

  /// Fetches classic vines (imported Vine platform videos).
  ///
  /// [sort] is the sort order: `'loops'` (most viral),
  /// `'trending'`, or `'recent'` (defaults to `'loops'`).
  /// [limit] is the maximum number of videos to return (defaults to 50).
  /// [offset] is the pagination offset for rank-based sorting.
  /// [before] is a Unix timestamp cursor for time-based pagination.
  ///
  /// Returns a list of [VideoStats] objects.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<List<VideoStats>> getClassicVines({
    String sort = 'loops',
    int limit = 50,
    int offset = 0,
    int? before,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final queryParams = _videoQueryParameters({
      'classic': 'true',
      'platform': 'vine',
      'sort': sort,
      'limit': limit.toString(),
    });
    if (sort == 'recent' && before != null) {
      queryParams['before'] = before.toString();
    } else if (offset > 0) {
      queryParams['offset'] = offset.toString();
    }

    final uri = Uri.parse(
      '$_baseUrl/api/videos',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        // Normalise the legacy `{"videos": [...]}` shape that was returned by
        // earlier funnelcake server builds before funnelcake#238.  All other
        // shapes (raw array, `{"data":[...], "pagination":{...}}` envelope) are
        // handled by _unwrapListResponse below.
        final raw = jsonDecode(response.body);
        final normalised =
            (raw is Map<String, dynamic> &&
                raw['videos'] is List &&
                raw['data'] == null)
            ? (raw['videos'] as List<dynamic>)
            : raw;

        final (:items, hasMore: _, nextCursor: _) = _unwrapListResponse(
          normalised,
        );

        return items
            .map((v) => VideoStats.fromJson(v as Map<String, dynamic>))
            .where((v) => v.id.isNotEmpty && v.videoUrl.isNotEmpty)
            .toList();
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch classic vines',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch classic vines: $e');
    }
  }

  /// Fetches trending hashtags.
  ///
  /// [limit] is the maximum number of hashtags to return
  /// (defaults to 20).
  ///
  /// Returns a list of [TrendingHashtag] objects sorted by
  /// recent activity.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not
  ///   configured.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<List<TrendingHashtag>> fetchTrendingHashtags({int limit = 20}) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final uri = Uri.parse(
      '$_baseUrl/api/hashtags/trending',
    ).replace(queryParameters: {'limit': limit.toString()});

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final (:items, hasMore: _, nextCursor: _) = _unwrapListResponse(
          jsonDecode(response.body),
        );

        return items
            .map((h) => TrendingHashtag.fromJson(h as Map<String, dynamic>))
            .where((h) => h.tag.isNotEmpty)
            .toList();
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch trending hashtags',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch trending hashtags: $e');
    }
  }

  /// Fetches stats for a specific video.
  ///
  /// [eventId] is the Nostr event ID for the video.
  ///
  /// Returns a [VideoStats] if found, or `null` if not found.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not
  ///   configured.
  /// - [FunnelcakeException] if the event ID is empty.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<VideoStats?> getVideoStats(String eventId) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (eventId.isEmpty) {
      throw const FunnelcakeException('Event ID cannot be empty');
    }

    final uri = Uri.parse('$_baseUrl/api/videos/$eventId/stats');

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return VideoStats.fromJson(data);
      } else if (response.statusCode == 404) {
        return null;
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch video stats',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch video stats: $e');
    }
  }

  /// The most videos one reuse policy refresh asks about, the server's limit.
  static const maxAudioReusePolicySubjects = 100;

  /// Refreshes the action-time takedown decision for one selected video.
  Future<AudioReusePolicy> refreshAudioReusePolicy({
    required int kind,
    required String pubkey,
    required String dTag,
  }) async {
    final policies = await refreshAudioReusePolicies([
      (kind: kind, pubkey: pubkey, dTag: dTag),
    ]);
    return policies.single;
  }

  /// Refreshes the reuse decisions for [videos], in their order.
  ///
  /// Asks in batches of [maxAudioReusePolicySubjects], side by side.
  ///
  /// Throws [FunnelcakeException] for a coordinate that is not an addressable
  /// video, before asking anything, and when any batch fails.
  Future<List<AudioReusePolicy>> refreshAudioReusePolicies(
    List<({int kind, String pubkey, String dTag})> videos,
  ) async {
    if (!isAvailable) throw const FunnelcakeNotConfiguredException();
    for (final video in videos) {
      if (video.kind != 34235 && video.kind != 34236) {
        throw const FunnelcakeException('Unsupported video kind');
      }
      if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(video.pubkey) ||
          video.dTag.isEmpty) {
        throw const FunnelcakeException('Invalid video coordinate');
      }
    }
    final batches = await Future.wait([
      for (
        var start = 0;
        start < videos.length;
        start += maxAudioReusePolicySubjects
      )
        _refreshAudioReusePolicyBatch(
          videos.sublist(
            start,
            math.min(start + maxAudioReusePolicySubjects, videos.length),
          ),
        ),
    ]);
    return [for (final batch in batches) ...batch];
  }

  Future<List<AudioReusePolicy>> _refreshAudioReusePolicyBatch(
    List<({int kind, String pubkey, String dTag})> videos,
  ) async {
    final uri = Uri.parse('$_baseUrl/api/videos/audio-reuse/bulk');
    final elapsed = Stopwatch()..start();
    try {
      final response = await _post(
        uri,
        body: {
          'videos': [
            for (final video in videos)
              {
                'kind': video.kind,
                'pubkey': video.pubkey.toLowerCase(),
                'd_tag': video.dTag,
              },
          ],
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return AudioReusePolicy.listFromRefreshJson(
          data,
          count: videos.length,
          elapsed: elapsed.elapsed,
        );
      }
      throw FunnelcakeApiException(
        message: 'Failed to refresh audio reuse policy',
        statusCode: response.statusCode,
        url: uri.toString(),
      );
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (error) {
      throw FunnelcakeException('Failed to refresh audio reuse policy: $error');
    }
  }

  /// Fetches the pubkeys that have liked a video, most recent first.
  ///
  /// [eventId] is the Nostr event ID (or d-tag) for the video.
  /// [addressableId] is the optional `kind:pubkey:d-tag` coordinate; the
  /// server resolves one itself when omitted, and an explicit value wins.
  /// [limit] is clamped server-side to [maxVideoLikersLimit], so a video with
  /// more likers than that needs several calls: pass the previous response's
  /// [PaginatedPubkeys.nextCursor] as [cursor] until it is null. Omitting
  /// [cursor] asks for the first page.
  ///
  /// Resolves the whole NIP-33 coordinate, not just the id passed in: the
  /// `e`-tag arm expands across every sibling revision, so reactions left on
  /// a superseded id before an edit are still returned (funnelcake#799).
  /// Downvotes, same-author kind-5 retractions, and moderated accounts are
  /// filtered out server-side, and pubkeys are deduplicated — so the result
  /// is smaller than the headline reaction count, which counts every
  /// reaction event.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not
  ///   configured.
  /// - [FunnelcakeException] if the event ID is empty.
  /// - [FunnelcakeNotFoundException] if the video is unknown to the API.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<PaginatedPubkeys> getVideoLikers(
    String eventId, {
    String? addressableId,
    int limit = maxVideoLikersLimit,
    String? cursor,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (eventId.isEmpty) {
      throw const FunnelcakeException('Event ID cannot be empty');
    }

    final queryParams = <String, String>{'limit': limit.toString()};
    if (addressableId != null && addressableId.isNotEmpty) {
      queryParams['a'] = addressableId;
    }
    if (cursor != null && cursor.isNotEmpty) {
      queryParams['cursor'] = cursor;
    }

    // Percent-encoded: [eventId] is a hex id or a `d` tag, and a d tag is
    // arbitrary UTF-8 that can arrive from an untrusted `naddr1` in a deep
    // link. Interpolated raw, a `?`, `#` or `/` in it retargets the request
    // — 'a?b' drops the `/likers` suffix and hits the video-details
    // endpoint, whose 200 response reduces to an empty liker list.
    final uri = Uri.parse(
      '$_baseUrl/api/videos/${Uri.encodeComponent(eventId)}/likers',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return PaginatedPubkeys.fromJson(data);
      } else if (response.statusCode == 404) {
        throw FunnelcakeNotFoundException(
          resource: 'Video likers',
          url: uri.toString(),
        );
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch video likers',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch video likers: $e');
    }
  }

  /// Fetches the votes on the NIP-88 poll [pollId], counted on the server.
  ///
  /// Each pubkey's vote counts once: its latest, or for a quiz its earliest,
  /// and only when it names an option of the poll. Deleted votes and votes
  /// from moderated accounts do not count. The answer leaves out how the
  /// caller voted; read that from the relays.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not
  ///   configured.
  /// - [FunnelcakeException] if the poll ID is empty.
  /// - [FunnelcakeNotFoundException] if the API knows no such poll or has no
  ///   such route.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<PollVoteTally> getPollResults(String pollId) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (pollId.isEmpty) {
      throw const FunnelcakeException('Poll ID cannot be empty');
    }

    final uri = Uri.parse(
      '$_baseUrl/api/polls/${Uri.encodeComponent(pollId)}/results',
    );

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return PollVoteTally.fromJson(data);
      } else if (response.statusCode == 404) {
        throw FunnelcakeNotFoundException(
          resource: 'Poll results',
          url: uri.toString(),
        );
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch poll results',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch poll results: $e');
    }
  }

  /// Fetches the videos responding to the video [videoId] names, by its
  /// event id or d-tag, newest first, and how many there are in all: its
  /// video replies, or for [VideoResponseType.joined] the videos that joined
  /// the Add yours chain it starts, which carry [hashtag].
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeException] if the video ID is empty, or a chain has no
  ///   hashtag.
  /// - [FunnelcakeNotFoundException] if the API knows no such video, or does
  ///   not offer responses yet.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<VideoResponsesResponse> getVideoResponses({
    required String videoId,
    required VideoResponseType type,
    String? hashtag,
    int limit = 20,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }
    if (videoId.isEmpty) {
      throw const FunnelcakeException('Video ID cannot be empty');
    }
    if (type == VideoResponseType.joined && (hashtag?.isEmpty ?? true)) {
      throw const FunnelcakeException('A chain needs its hashtag');
    }

    final uri =
        Uri.parse(
          '$_baseUrl/api/videos/${Uri.encodeComponent(videoId)}/responses',
        ).replace(
          queryParameters: {
            'type': type.name,
            'limit': limit.toString(),
            'tag': ?hashtag,
          },
        );

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final (:items, :hasMore, nextCursor: _) = _unwrapListResponse(decoded);
        final total = decoded is Map<String, dynamic>
            ? (decoded['total'] as num?)?.toInt()
            : null;
        final videos = <VideoStats>[];
        final rows = <Map<String, dynamic>>[];
        for (final row in items.whereType<Map<String, dynamic>>()) {
          final video = VideoStats.fromJson(row);
          if (video.id.isEmpty || video.videoUrl.isEmpty) continue;
          videos.add(video);
          rows.add(row['event'] as Map<String, dynamic>? ?? row);
        }
        return VideoResponsesResponse(
          videos: videos,
          total: total ?? items.length,
          rows: rows,
          hasMore: hasMore ?? false,
        );
      } else if (response.statusCode == 404) {
        throw FunnelcakeNotFoundException(
          resource: 'Video responses',
          url: uri.toString(),
        );
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch video responses',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch video responses: $e');
    }
  }

  /// Fetches view count for a specific video.
  ///
  /// [eventId] is the Nostr event ID for the video.
  ///
  /// Returns the view count as an `int`. Returns `0` for 404
  /// responses (video has no views yet).
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not
  ///   configured.
  /// - [FunnelcakeException] if the event ID is empty.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<int> getVideoViews(String eventId) async {
    final stats = await getVideoViewStats(eventId);
    return stats.views ?? 0;
  }

  /// Fetches total views and unique viewers for a specific video.
  Future<VideoViewStats> getVideoViewStats(String eventId) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (eventId.isEmpty) {
      throw const FunnelcakeException('Event ID cannot be empty');
    }

    final uri = Uri.parse('$_baseUrl/api/videos/$eventId/views');

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic>) {
          return VideoViewStats.fromJson(data);
        }
        return const VideoViewStats();
      } else if (response.statusCode == 404) {
        return const VideoViewStats(views: 0);
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch video views',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch video views: $e');
    }
  }

  /// Fetches the ranked public badge gallery and video previews in one read.
  Future<List<IndexedBadgeCard>> getBadgeDiscovery() async {
    if (!isAvailable) throw const FunnelcakeNotConfiguredException();
    final uri = Uri.parse(
      '$_baseUrl/api/badges/discovery?limit=$badgeDiscoveryPageLimit',
    );
    late http.Response response;
    try {
      response = await _sendGet(uri).timeout(_timeout);
    } on TimeoutException catch (_, stackTrace) {
      Error.throwWithStackTrace(
        FunnelcakeTimeoutException(uri.toString()),
        stackTrace,
      );
    } on FunnelcakeException {
      rethrow;
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(
        FunnelcakeException('Failed to fetch badge discovery', cause: error),
        stackTrace,
      );
    }
    if (response.statusCode != 200) {
      throw FunnelcakeApiException(
        message: 'Badge discovery unavailable',
        statusCode: response.statusCode,
        url: uri.toString(),
      );
    }
    try {
      return parseBadgeDiscoveryResponse(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(
        FunnelcakeException('Invalid badge discovery response', cause: error),
        stackTrace,
      );
    }
  }

  /// Badges [pubkey] accepted onto their profile, newest award first.
  ///
  /// A badge awarded more than once comes back once per award, and an award
  /// may be signed by someone other than the badge's creator. A malformed
  /// entry is skipped with a warning. Throws a [FunnelcakeException] on an
  /// HTTP failure or a malformed response.
  Future<List<UserBadge>> getUserBadges(String pubkey) async {
    if (!isAvailable) throw const FunnelcakeNotConfiguredException();
    final uri = Uri.parse(
      '$_baseUrl/api/users/${Uri.encodeComponent(pubkey)}/badges',
    );
    try {
      final response = await _get(uri);
      if (response.statusCode != 200) {
        throw FunnelcakeApiException(
          message: 'Failed to fetch user badges',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final entries = data['badges'] as List<dynamic>;
      final badges = [for (final badge in entries) ?_userBadgeOrNull(badge)];
      final dropped = entries.length - badges.length;
      if (dropped > 0) {
        // Dropping every entry would otherwise look like no badges at all.
        warningLogger(
          'Dropped $dropped of ${entries.length} user badges as malformed',
        );
      }
      return badges;
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (error) {
      throw FunnelcakeException(
        'Failed to fetch user badges: $error',
        cause: error,
      );
    }
  }

  /// One entry of a user's badges, or null when it is malformed.
  ///
  /// A bad entry is dropped rather than failing the whole list: callers also
  /// read badges from relays, which fill in whatever is dropped here.
  static UserBadge? _userBadgeOrNull(Object? badge) {
    if (badge is! Map<String, dynamic>) return null;
    try {
      return UserBadge.fromJson(badge);
    } on FormatException {
      return null;
    }
  }

  /// Fetches a page of raw badge definition events published by [issuer].
  ///
  /// [limit] is the page size (the API accepts 1 through 100). [cursor] is
  /// the opaque [BadgeDefinitionsResponse.nextCursor] from the previous page.
  /// HTTP failures and malformed responses throw instead of returning an
  /// authoritative empty catalogue.
  Future<BadgeDefinitionsResponse> getBadgeDefinitions({
    required String issuer,
    int limit = 100,
    String? cursor,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final uri = Uri.parse('$_baseUrl/api/badges').replace(
      queryParameters: {
        'issuer': issuer,
        'limit': limit.toString(),
        'cursor': ?cursor,
      },
    );

    try {
      final response = await _get(uri);
      if (response.statusCode != 200) {
        throw FunnelcakeApiException(
          message: 'Failed to fetch badge definitions',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }

      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Malformed badge definitions response');
      }
      return BadgeDefinitionsResponse.fromJson(data);
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (error) {
      throw FunnelcakeException(
        'Failed to fetch badge definitions: $error',
        cause: error,
      );
    }
  }

  /// Fetches the full Nostr event for a specific video route ID.
  ///
  /// [videoId] accepts either a canonical event ID or a stable shared ID
  /// supported by the Funnelcake API.
  ///
  /// Returns the raw [Event] when found, or `null` for 404 responses.
  Future<Event?> getVideoEvent(String videoId) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (videoId.isEmpty) {
      throw const FunnelcakeException('Video ID cannot be empty');
    }

    // Percent-encoded for the reason [getVideoLikers] is:
    // [videoId] is a hex id or a `d` tag, and a d tag decoded from an
    // untrusted `naddr1` is arbitrary UTF-8. Raw, a `?`, `#` or `/` in it
    // retargets the request at a different endpoint.
    final uri = Uri.parse(
      '$_baseUrl/api/videos/${Uri.encodeComponent(videoId)}',
    );

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic>) {
          final eventJson = data['event'];
          if (eventJson is Map<String, dynamic>) {
            return Event.fromJson(eventJson);
          }
          // Some server builds may return the raw event object directly.
          if (data['id'] is String &&
              data['pubkey'] is String &&
              data['created_at'] != null &&
              data['kind'] != null) {
            return Event.fromJson(data);
          }
        }
        throw const FunnelcakeException('Malformed video event response');
      } else if (response.statusCode == 404) {
        return null;
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch video event',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch video event: $e');
    }
  }

  /// Fetches the Nostr event of any kind with [eventId].
  ///
  /// Returns null when the server has no visible event with that id, which
  /// includes one that was deleted or that moderation hides, and a version of
  /// a video that an edit has replaced (see [getVideoRevisions]).
  ///
  /// Throws a [FunnelcakeException] when the server could not answer.
  Future<Event?> getEvent(String eventId) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (eventId.isEmpty) {
      throw const FunnelcakeException('Event ID cannot be empty');
    }

    final uri = Uri.parse(
      '$_baseUrl/api/event/${Uri.encodeComponent(eventId)}',
    );

    try {
      final response = await _get(uri);

      if (response.statusCode == 404) return null;
      if (response.statusCode != 200) {
        throw FunnelcakeApiException(
          message: 'Failed to fetch event',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic> || data['id'] != eventId) {
        throw const FunnelcakeException('Malformed event response');
      }
      return Event.fromJson(data);
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch event: $e', cause: e);
    }
  }

  /// Fetches the event ids of every version of the video [eventId] belongs to,
  /// oldest first. Editing a video gives it a new event id.
  ///
  /// Returns an empty list when [eventId] is not a video the server knows. A
  /// listed version may be deleted or hidden: only [getEvent] can tell.
  ///
  /// Throws a [FunnelcakeException] when the server could not answer.
  Future<List<String>> getVideoRevisions(String eventId) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (eventId.isEmpty) {
      throw const FunnelcakeException('Event ID cannot be empty');
    }

    final uri = Uri.parse('$_baseUrl/api/videos/revisions/bulk');

    try {
      final response = await _post(
        uri,
        body: {
          'event_ids': [eventId],
        },
      );

      if (response.statusCode != 200) {
        throw FunnelcakeApiException(
          message: 'Failed to fetch video revisions',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
      return switch (jsonDecode(response.body)) {
        {'revisions': final Map<String, dynamic> revisions} =>
          switch (revisions[eventId]) {
            null => const [],
            final List<dynamic> ids => ids.cast<String>().toList(),
            _ => throw const FunnelcakeException(
              'Malformed video revisions response',
            ),
          },
        _ => throw const FunnelcakeException(
          'Malformed video revisions response',
        ),
      };
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException(
        'Failed to fetch video revisions: $e',
        cause: e,
      );
    }
  }

  /// Fetches paginated comments for a specific video.
  ///
  /// [videoId] accepts either a video event ID or a d-tag supported by
  /// the FunnelCake API.
  ///
  /// Returns a [VideoCommentsResponse] on success, or `null` when the video
  /// is not found.
  Future<VideoCommentsResponse?> getVideoComments({
    required String videoId,
    String sort = 'newest',
    int limit = 25,
    int offset = 0,
    String? cacheBustToken,
    bool includeVotes = true,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (videoId.isEmpty) {
      throw const FunnelcakeException('Video ID cannot be empty');
    }

    // The comments response is edge-cached (surrogate-control max-age) and is
    // NOT purged when a new Kind 1111 comment/reply is ingested, so a same-URL
    // re-fetch can return a stale list for the cache TTL. When the caller
    // passes a [cacheBustToken] (e.g. after the local user just posted), it
    // becomes a query param so the edge serves a fresh response. The token is
    // stable within a post window, so it does not create unbounded cache keys.
    final uri = Uri.parse('$_baseUrl/api/v2/videos/$videoId/comments').replace(
      queryParameters: {
        'sort': sort,
        'limit': limit.toString(),
        'offset': offset.toString(),
        if (includeVotes) 'include': 'votes',
        if (cacheBustToken != null && cacheBustToken.isNotEmpty)
          '_cb': cacheBustToken,
      },
    );

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return VideoCommentsResponse.fromJson(data, offset: offset);
      } else if (response.statusCode == 404) {
        return null;
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch video comments',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch video comments: $e');
    }
  }

  /// Exact URL to sign for the NIP-98 owner profile-version check.
  Uri currentProfileVersionUri({required String pubkey}) =>
      Uri.parse('$_baseUrl/api/users/$pubkey/profile-version');

  /// Returns the current Kind 0 ID agreed on by Funnelcake's replicas.
  ///
  /// A missing profile or unavailable version check cannot confirm a
  /// candidate event. Transient refusals are left to the caller's save retry.
  Future<String?> getCurrentProfileVersion({
    required String pubkey,
    required String authorization,
  }) async {
    if (!isAvailable) throw const FunnelcakeNotConfiguredException();
    final uri = currentProfileVersionUri(pubkey: pubkey);
    try {
      final response = await _httpClient
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              'Authorization': authorization,
              ...buildDivineClientHeaders(appVersion: _appVersion),
            },
          )
          .timeout(_timeout);
      if (response.statusCode == 404) return null;
      if (response.statusCode != 200) {
        throw FunnelcakeApiException(
          message: 'Failed to confirm the current Kind 0',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
      final json = jsonDecode(response.body);
      if (json case {
        'event_id': final String id,
      } when RegExp(r'^[0-9a-f]{64}$').hasMatch(id)) {
        return id;
      }
      throw const FunnelcakeException('Invalid profile version response');
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on http.ClientException {
      throw const FunnelcakeException('Profile version request failed');
    } on FormatException {
      throw const FunnelcakeException('Invalid profile version response');
    }
  }

  /// Fetches user profile data.
  ///
  /// [pubkey] is the user's public key (hex format).
  ///
  /// Returns [UserProfileFound] if the user has published a Kind 0 profile,
  /// [UserProfileNotPublished] if the user exists in Funnelcake but has never
  /// published one, [UserProfileVanished] if the account asked to be erased and
  /// the server is serving no profile for it, or `null` if the user is not
  /// found at all (404).
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not
  ///   configured.
  /// - [FunnelcakeException] if the pubkey is empty.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<UserProfileResult?> getUserProfile(String pubkey) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (pubkey.isEmpty) {
      throw const FunnelcakeException('Pubkey cannot be empty');
    }

    final uri = Uri.parse('$_baseUrl/api/users/$pubkey');

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final profileJson = data['profile'] as Map<String, dynamic>?;
        final socialJson = data['social'] as Map<String, dynamic>?;
        final statsJson = data['stats'] as Map<String, dynamic>?;
        final engagementJson = data['engagement'] as Map<String, dynamic>?;
        final hasVanishRequest = data['has_vanish_request'] == true;
        final ogDivinerValue = data['is_og_diviner'];
        final isOgDiviner = ogDivinerValue is bool ? ogDivinerValue : null;

        // `has_vanish_request` is historical, not a tombstone by itself. A
        // completed vanish can later publish post-boundary Kind 0 metadata and
        // the server serves that as live. Only a suppressed/missing profile with
        // the flag should render as a deleted account. Absent means the server
        // predates the field, preserving the previous not-published behaviour.
        if (hasVanishRequest && profileJson == null) {
          return UserProfileVanished(pubkey: pubkey);
        }

        final social = socialJson != null
            ? ProfileSocialData.fromJson(socialJson)
            : null;
        final stats = statsJson != null
            ? ProfileStatsData.fromJson(statsJson)
            : null;
        final engagement = engagementJson != null
            ? ProfileEngagementData.fromJson(engagementJson)
            : null;

        if (profileJson != null &&
            (profileJson['name'] != null ||
                profileJson['display_name'] != null)) {
          return UserProfileFound(
            profile: UserProfileData.fromJson(pubkey, profileJson),
            social: social,
            stats: stats,
            engagement: engagement,
            isOgDiviner: isOgDiviner,
          );
        }

        // User exists in Funnelcake but has never published a Kind 0 event.
        return UserProfileNotPublished(
          pubkey: pubkey,
          social: social,
          stats: stats,
          engagement: engagement,
          isOgDiviner: isOgDiviner,
        );
      } else if (response.statusCode == 404) {
        return null;
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch user profile',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch user profile: $e');
    }
  }

  /// Fetches social counts (follower/following) for a user.
  ///
  /// [pubkey] is the user's public key (hex format).
  ///
  /// Returns a [SocialCounts] if found, or `null` if not found.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not
  ///   configured.
  /// - [FunnelcakeException] if the pubkey is empty.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<SocialCounts?> getSocialCounts(String pubkey) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (pubkey.isEmpty) {
      throw const FunnelcakeException('Pubkey cannot be empty');
    }

    final uri = Uri.parse('$_baseUrl/api/users/$pubkey/social');

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return SocialCounts.fromJson(data);
      } else if (response.statusCode == 404) {
        return null;
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch social counts',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch social counts: $e');
    }
  }

  /// Fetches the sounds a user has published, newest first, each with its
  /// [SoundStats.usageCount].
  ///
  /// [pubkey] is the user's public key (hex format).
  /// [limit] is the maximum number of results; the server caps it at 100.
  /// [offset] is the pagination offset (defaults to 0).
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not
  ///   configured.
  /// - [FunnelcakeException] if the pubkey is empty.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<List<SoundStats>> getUserSounds({
    required String pubkey,
    int limit = 50,
    int offset = 0,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (pubkey.isEmpty) {
      throw const FunnelcakeException('Pubkey cannot be empty');
    }

    final queryParams = <String, String>{'limit': limit.toString()};
    if (offset > 0) {
      queryParams['offset'] = offset.toString();
    }

    final uri = Uri.parse(
      '$_baseUrl/api/users/$pubkey/sounds',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List<dynamic>;
        return data
            .whereType<Map<String, dynamic>>()
            .map(SoundStats.fromJson)
            .toList();
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch user sounds',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch user sounds: $e', cause: e);
    }
  }

  /// Searches published sounds for [query], best match first, each with its
  /// [SoundStats.usageCount].
  ///
  /// The server matches titles, tags, creators and descriptions despite
  /// typos and partial words, and ranks by how well a sound matches, then by
  /// its use, trend, age and creator, with Divine's own sounds first among
  /// equal matches.
  ///
  /// [kind] narrows the search to music or to effects as the server's audio
  /// analysis classified them; `null` searches every sound. [authors] narrows
  /// it to sounds by those creators, given as hex pubkeys; empty searches
  /// every creator's. [SoundListSort.recent] orders equally good matches
  /// newest first, ahead of Divine's own, the best matches still leading;
  /// [SoundListSort.trending] and `null` keep the server's blended rank.
  /// [limit] is the
  /// most sounds a page holds; the server takes 1 to 100. [cursor] is the
  /// [SoundSearchResponse.nextCursor] of the page before. A page can hold
  /// fewer sounds than [limit], none even, and still not be the last; follow
  /// [SoundSearchResponse.nextCursor] until it is `null`.
  ///
  /// Throws:
  /// - [ArgumentError] if [authors] holds more than [maxSoundListAuthors].
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeException] if [query] is blank, since the endpoint lists
  ///   sounds instead of searching without one.
  /// - [FunnelcakeApiException] if the request fails; status 503 when the
  ///   server's sound search is unavailable.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors, a malformed answer included.
  Future<SoundSearchResponse> searchSounds({
    required String query,
    SoundKind? kind,
    List<String> authors = const [],
    SoundListSort? sort,
    int limit = 50,
    String? cursor,
  }) async {
    if (authors.length > maxSoundListAuthors) {
      throw ArgumentError.value(
        authors.length,
        'authors',
        'At most $maxSoundListAuthors creators',
      );
    }
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      throw const FunnelcakeException('Search query cannot be empty');
    }

    final uri = Uri.parse('$_baseUrl/api/v2/search/sounds').replace(
      queryParameters: {
        'q': trimmed,
        if (kind != null) 'kind': _soundKindParameter(kind),
        if (authors.isNotEmpty) 'authors': authors.join(','),
        if (sort != null) 'sort': sort.name,
        'limit': limit.toString(),
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );

    try {
      final response = await _get(uri);
      if (response.statusCode != 200) {
        throw FunnelcakeApiException(
          message: 'Failed to search sounds',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }

      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Malformed sound search response');
      }
      return SoundSearchResponse.fromJson(data);
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to search sounds: $e', cause: e);
    }
  }

  /// Most creators one [listSounds] call can narrow its list to.
  static const maxSoundListAuthors = 100;

  /// Lists published sounds without a search query, from the server's sound
  /// index, each with its [SoundStats.usageCount].
  ///
  /// The list leaves out sounds the server's audio analysis found to be only
  /// someone talking, sounds it found silent, and sounds whose file is gone.
  ///
  /// [sort] orders it newest first or by trending score. [authors] narrows it
  /// to sounds by those creators, given as hex pubkeys; empty lists every
  /// creator's. [kind] narrows it to music or to effects as the analysis
  /// classified them; `null` lists every kind. [cursor] is the
  /// [SoundSearchResponse.nextCursor] of the page before. A page can hold
  /// fewer sounds than [limit], none even, and still not be the last.
  ///
  /// Throws:
  /// - [ArgumentError] if [authors] holds more than [maxSoundListAuthors].
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeApiException] if the request fails; status 503 when the
  ///   server's sound index is unavailable.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors, a malformed answer included.
  Future<SoundSearchResponse> listSounds({
    SoundListSort sort = SoundListSort.recent,
    List<String> authors = const [],
    SoundKind? kind,
    int limit = 50,
    String? cursor,
  }) async {
    if (authors.length > maxSoundListAuthors) {
      throw ArgumentError.value(
        authors.length,
        'authors',
        'At most $maxSoundListAuthors creators',
      );
    }
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final uri = Uri.parse('$_baseUrl/api/v2/search/sounds').replace(
      queryParameters: {
        'sort': sort.name,
        if (authors.isNotEmpty) 'authors': authors.join(','),
        if (kind != null) 'kind': _soundKindParameter(kind),
        'limit': limit.toString(),
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );

    try {
      final response = await _get(uri);
      if (response.statusCode != 200) {
        throw FunnelcakeApiException(
          message: 'Failed to list sounds',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }

      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Malformed sound list response');
      }
      return SoundSearchResponse.fromJson(data);
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to list sounds: $e', cause: e);
    }
  }

  /// The `kind` parameter of the sound index for [kind].
  static String _soundKindParameter(SoundKind kind) => switch (kind) {
    SoundKind.music => 'music',
    SoundKind.effect => 'sfx',
  };

  /// Most lists one [searchLists] page holds, the server's limit.
  static const maxListSearchLimit = 100;

  /// Most hydrated items one [getListItemDetails] page holds, matching
  /// Funnelcake's `MAX_LIST_ITEM_DETAILS_BATCH`.
  static const maxListItemDetailsLimit = 25;

  /// Searches public NIP-51 lists by [query] against their title and
  /// description, from the server's list index.
  ///
  /// Every word of [query] must match. Cards come best match first: exact
  /// titles, then title prefixes, then other title matches, then by loops and
  /// members. Deleted lists, moderation sets and the empty default video list
  /// are left out; the index refreshes every 30 minutes, so a list published
  /// since may be missing. [kind] narrows the search to one list kind; `null`
  /// searches both. [cursor] is the [ListSearchResponse.nextCursor] of the
  /// page before.
  ///
  /// Throws:
  /// - [ArgumentError] if [limit] is not between 1 and [maxListSearchLimit].
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeException] if [query] is blank.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors, a malformed answer included.
  Future<ListSearchResponse> searchLists({
    required String query,
    PublicListKind? kind,
    int limit = 25,
    String? cursor,
  }) async {
    if (limit < 1 || limit > maxListSearchLimit) {
      throw ArgumentError.value(
        limit,
        'limit',
        'Must be between 1 and $maxListSearchLimit',
      );
    }
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      throw const FunnelcakeException('Search query cannot be empty');
    }

    final uri = Uri.parse('$_baseUrl/api/v2/search/lists').replace(
      queryParameters: {
        'q': trimmed,
        if (kind != null) 'kind': kind.value.toString(),
        'limit': limit.toString(),
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    return _getListPage(uri, action: 'search lists');
  }

  /// Public NIP-51 lists of [kind], most recently updated first unless
  /// [sort] says otherwise, from the server's list index, for browsing
  /// without a search term.
  ///
  /// Leaves out what [searchLists] leaves out, plus empty lists and
  /// direct-message bookkeeping sets; a people list appears only when its
  /// owner has posted a video. The index refreshes every 30 minutes. [cursor]
  /// is the [ListSearchResponse.nextCursor] of the page before.
  ///
  /// [series] keeps only video series or leaves them out; it applies to
  /// [PublicListKind.videos] only. A server from before series discovery
  /// ignores it, so callers check [PublicListCard.isSeries] themselves.
  ///
  /// [sort] picks the order, [PublicListSort.recent] when omitted. A server
  /// from before list sorting ignores it and returns that order anyway.
  ///
  /// [client] keeps only the lists whose latest revision names that app in
  /// its `client` tag; omitted, lists from every app come back. A server
  /// from before this filter ignores it.
  ///
  /// Throws:
  /// - [ArgumentError] if [limit] is not between 1 and [maxListSearchLimit],
  ///   or [series] is given for [PublicListKind.people].
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors, a malformed answer included.
  Future<ListSearchResponse> discoverLists({
    required PublicListKind kind,
    int limit = 25,
    String? cursor,
    PublicListSeriesFilter? series,
    PublicListSort? sort,
    PublicListClientFilter? client,
  }) async {
    if (limit < 1 || limit > maxListSearchLimit) {
      throw ArgumentError.value(
        limit,
        'limit',
        'Must be between 1 and $maxListSearchLimit',
      );
    }
    if (series != null && kind != PublicListKind.videos) {
      throw ArgumentError.value(
        series,
        'series',
        'Only video lists can be series',
      );
    }
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final uri = Uri.parse('$_baseUrl/api/v2/lists/discover').replace(
      queryParameters: {
        'kind': kind.value.toString(),
        'limit': limit.toString(),
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        'series': ?series?.value,
        'sort': ?sort?.value,
        'client': ?client?.value,
      },
    );
    return _getListPage(uri, action: 'discover lists');
  }

  /// Fetches hydrated video items for a public NIP-51 list from
  /// `GET /api/v2/lists/{pubkey}/{d_tag}/items?include=details`.
  ///
  /// Throws:
  /// - [ArgumentError] if [limit] is not between 1 and
  ///   [maxListItemDetailsLimit].
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeException] if the list coordinates are invalid or parsing
  ///   fails.
  /// - [FunnelcakeNotFoundException] if the list does not exist or is hidden.
  /// - [FunnelcakeApiException] if the request fails with another HTTP error.
  /// - [FunnelcakeTimeoutException] if the request times out.
  Future<ListItemDetailsResponse> getListItemDetails({
    required String pubkey,
    required String dTag,
    PublicListKind? kind,
    int limit = maxListItemDetailsLimit,
    String? cursor,
  }) async {
    if (limit < 1 || limit > maxListItemDetailsLimit) {
      throw ArgumentError.value(
        limit,
        'limit',
        'Must be between 1 and $maxListItemDetailsLimit',
      );
    }
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final normalizedPubkey = pubkey.trim().toLowerCase();
    if (!NostrHexUtils.isValidPubkey(normalizedPubkey) ||
        dTag.trim().isEmpty ||
        dTag == '.' ||
        dTag == '..') {
      throw const FunnelcakeException(
        'List coordinates require a hex pubkey and a valid d-tag',
      );
    }

    final uri =
        Uri.parse(
          '$_baseUrl/api/v2/lists/${Uri.encodeComponent(normalizedPubkey)}'
          '/${Uri.encodeComponent(dTag)}/items',
        ).replace(
          queryParameters: _videoQueryParameters({
            'include': 'details',
            'limit': limit.toString(),
            if (kind != null) 'kind': kind.value.toString(),
            if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
          }),
        );

    try {
      final response = await _get(uri);
      if (response.statusCode == 404) {
        throw FunnelcakeNotFoundException(
          resource: 'List',
          url: uri.toString(),
        );
      }
      if (response.statusCode != 200) {
        throw FunnelcakeApiException(
          message: 'Failed to get list items',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }

      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic> || data['data'] is! List) {
        throw const FormatException('Malformed list items response');
      }
      final (:items, :hasMore, :nextCursor) = _unwrapListResponse(data);
      final normalizedNextCursor = nextCursor != null && nextCursor.isNotEmpty
          ? nextCursor
          : null;
      final videos = <VideoStats>[];
      for (final item in items) {
        if (item is! Map<String, dynamic>) continue;
        try {
          final stats = VideoStats.fromJson(item);
          if (stats.id.isNotEmpty && stats.videoUrl.isNotEmpty) {
            videos.add(stats);
          }
        } on FormatException {
          continue;
          // Malformed external JSON can fail typed casts on a single row.
          // ignore: avoid_catching_errors
        } on TypeError {
          continue;
        }
      }
      return ListItemDetailsResponse(
        videos: videos,
        nextCursor: normalizedNextCursor,
        hasMore: hasMore ?? normalizedNextCursor != null,
      );
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to get list items: $e', cause: e);
    }
  }

  /// One page of list cards at [uri]; [action] names the call in errors.
  Future<ListSearchResponse> _getListPage(
    Uri uri, {
    required String action,
  }) async {
    try {
      final response = await _get(uri);
      if (response.statusCode != 200) {
        throw FunnelcakeApiException(
          message: 'Failed to $action',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }

      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic>) {
        throw FormatException('Malformed answer to $action');
      }
      return ListSearchResponse.fromJson(data);
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to $action: $e', cause: e);
    }
  }

  /// Fetches a paginated list of followers for a user.
  ///
  /// [pubkey] is the user's public key (hex format).
  /// [limit] is the maximum number of results (defaults to 100).
  /// [offset] is the pagination offset (defaults to 0).
  ///
  /// Returns a [PaginatedPubkeys] with follower pubkeys.
  ///
  /// [query] narrows the page to profiles whose name, display name, or
  /// NIP-05 contains it. A blank query is omitted from the request, so the
  /// caller does not have to special-case an empty search field.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not
  ///   configured.
  /// - [FunnelcakeException] if the pubkey is empty.
  /// - [FunnelcakeNotFoundException] if not found.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<PaginatedPubkeys> getFollowers({
    required String pubkey,
    int limit = 100,
    int offset = 0,
    String? query,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (pubkey.isEmpty) {
      throw const FunnelcakeException('Pubkey cannot be empty');
    }

    final queryParams = <String, String>{'limit': limit.toString()};
    if (offset > 0) {
      queryParams['offset'] = offset.toString();
    }
    final trimmedQuery = query?.trim();
    if (trimmedQuery != null && trimmedQuery.isNotEmpty) {
      queryParams['q'] = trimmedQuery;
    }

    final uri = Uri.parse(
      '$_baseUrl/api/users/$pubkey/followers',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return PaginatedPubkeys.fromJson(data);
      } else if (response.statusCode == 404) {
        throw FunnelcakeNotFoundException(
          resource: 'Followers',
          url: uri.toString(),
        );
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch followers',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch followers: $e');
    }
  }

  /// Fetches a paginated list of users that a user follows.
  ///
  /// [pubkey] is the user's public key (hex format).
  /// [limit] is the maximum number of results (defaults to 100).
  /// [offset] is the pagination offset (defaults to 0).
  ///
  /// Returns a [PaginatedPubkeys] with following pubkeys.
  ///
  /// [query] narrows the page to profiles whose name, display name, or
  /// NIP-05 contains it. A blank query is omitted from the request, so the
  /// caller does not have to special-case an empty search field.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not
  ///   configured.
  /// - [FunnelcakeException] if the pubkey is empty.
  /// - [FunnelcakeNotFoundException] if not found.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<PaginatedPubkeys> getFollowing({
    required String pubkey,
    int limit = 100,
    int offset = 0,
    String? query,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (pubkey.isEmpty) {
      throw const FunnelcakeException('Pubkey cannot be empty');
    }

    final queryParams = <String, String>{'limit': limit.toString()};
    if (offset > 0) {
      queryParams['offset'] = offset.toString();
    }
    final trimmedQuery = query?.trim();
    if (trimmedQuery != null && trimmedQuery.isNotEmpty) {
      queryParams['q'] = trimmedQuery;
    }

    final uri = Uri.parse(
      '$_baseUrl/api/users/$pubkey/following',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return PaginatedPubkeys.fromJson(data);
      } else if (response.statusCode == 404) {
        throw FunnelcakeNotFoundException(
          resource: 'Following',
          url: uri.toString(),
        );
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch following',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch following: $e');
    }
  }

  /// Reads a private Classics page with immediate, request-only feedback.
  ///
  /// The endpoint is additive: 404 means the rollout is disabled or the server
  /// predates it. Repositories own the archive fallback in that case.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeNotFoundException] if the endpoint is disabled or absent.
  /// - [FunnelcakeApiException] for any other non-200 response.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] if the client is disposed, the transport fails,
  ///   or the response is malformed.
  Future<RecommendationsResponse> getClassicRecommendations({
    required ClassicRecommendationsRequest request,
    String? userPubkey,
  }) async {
    if (!isAvailable) throw const FunnelcakeNotConfiguredException();
    if (_isDisposed) {
      throw const FunnelcakeException(
        'Classic recommendations client disposed',
      );
    }
    final uri = Uri.parse(
      '$_baseUrl/api/v2/videos/classics/recommendations',
    ).replace(queryParameters: _videoQueryParameters(const {}));
    // Retry belongs to the owning session, which can re-read consent and
    // identity. A transport backoff must not replay prior private context after
    // that context has been withdrawn.
    final http.Response response;
    try {
      response = await _httpClient
          .post(
            uri,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              'Cache-Control': 'no-store',
              ...buildDivineClientHeaders(appVersion: _appVersion),
              if (userPubkey != null && userPubkey.isNotEmpty)
                'X-Pubkey': userPubkey,
            },
            body: jsonEncode(request.toJson()),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on Exception catch (error) {
      throw FunnelcakeException(
        'Failed to fetch classic recommendations: $error',
        cause: error,
      );
    }
    if (response.statusCode == 404) {
      throw FunnelcakeNotFoundException(
        resource: 'Classic recommendations',
        url: uri.toString(),
      );
    }
    if (response.statusCode != 200) {
      throw FunnelcakeApiException(
        message: 'Failed to fetch classic recommendations',
        statusCode: response.statusCode,
        url: uri.toString(),
      );
    }
    try {
      final raw = jsonDecode(response.body) as Map<String, dynamic>;
      final (:items, :hasMore, :nextCursor) = _unwrapListResponse(raw);
      return RecommendationsResponse(
        videos: items
            .map((item) => VideoStats.fromJson(item as Map<String, dynamic>))
            .where((video) => video.id.isNotEmpty && video.videoUrl.isNotEmpty)
            .toList(),
        source: raw['source'] as String? ?? 'unknown',
        hasMore: hasMore ?? nextCursor != null,
        nextCursor: nextCursor,
      );
    } on FormatException {
      throw const FunnelcakeException(
        'Invalid classic recommendations response',
      );
      // Malformed external JSON can fail typed model casts as well as decoding.
      // ignore: avoid_catching_errors
    } on TypeError {
      throw const FunnelcakeException(
        'Invalid classic recommendations response',
      );
    }
  }

  /// Fetches personalized video recommendations for a user.
  ///
  /// [pubkey] is the user's public key (hex format).
  /// [limit] is the maximum number of videos (defaults to 20).
  /// [fallback] is the strategy when personalization is unavailable
  /// (`'popular'` or `'recent'`, defaults to `'popular'`).
  /// [category] is an optional hashtag/category filter.
  /// [cursor] is the opaque cursor returned by a previous response.
  /// [seed] is an optional opaque per-session value used by the backend
  /// to vary ordering while keeping cursor pagination coherent.
  ///
  /// Returns a [RecommendationsResponse] with videos and source.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not
  ///   configured.
  /// - [FunnelcakeException] if the pubkey is empty.
  /// - [FunnelcakeNotFoundException] if the endpoint is not
  ///   deployed.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<RecommendationsResponse> getRecommendations({
    required String pubkey,
    int limit = 20,
    String fallback = 'popular',
    String? category,
    String? cursor,
    String? seed,
    String? seedVideoId,
    String? sessionTopics,
    List<String> preferredLanguages = const [],
    String? viewerCountry,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (pubkey.isEmpty) {
      throw const FunnelcakeException('Pubkey cannot be empty');
    }

    final queryParams = <String, String>{
      'limit': limit.toString(),
      'fallback': fallback,
    };
    if (category != null && category.isNotEmpty) {
      queryParams['category'] = category;
    }
    if (cursor != null && cursor.isNotEmpty) {
      queryParams['cursor'] = cursor;
    }
    if (seed != null && seed.isNotEmpty) {
      queryParams['seed'] = seed;
    }
    if (seedVideoId != null && seedVideoId.isNotEmpty) {
      queryParams['seed_video_id'] = seedVideoId;
    }
    _addViewerPreferenceQueryParameters(
      queryParams,
      preferredLanguages: preferredLanguages,
      viewerCountry: viewerCountry,
    );

    final uri = Uri.parse(
      '$_baseUrl/api/users/$pubkey/recommendations',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _retryRead(
        uri,
        () => _sendGet(uri, sessionTopics: sessionTopics),
        // Funnelcake's recommendations handler spends up to ~11s of internal
        // budget before returning 500 when its fallback pool times out.
        // Retrying 500 inside a 15s total budget leaves too little time for a
        // second attempt to finish, turning an 8-11s 500 into a 15s timeout
        // and doubling backend load instead of letting the caller fall back.
        terminalStatusCodes: const {500},
      );

      if (response.statusCode == 200) {
        final raw = jsonDecode(response.body) as Map<String, dynamic>;

        // Tolerate both the legacy shape `{"videos": [...], "source": ...}`
        // and the post-funnelcake#238 envelope
        // `{"data": [...], "pagination": {...}, "source": ...}`.
        // Mirrors divine-web#277 `fetchRecommendations` logic.
        final videosData =
            (raw['videos'] as List<dynamic>?) ??
            (raw['data'] as List<dynamic>?) ??
            <dynamic>[];

        final ids = raw['runway_video_ids'];
        final treatment = raw['exploration_variant'] == 'treatment';
        final runwayIds = treatment && ids is List
            ? ids.whereType<String>().toSet()
            : const <String>{};
        final videos = videosData
            .map(
              (v) => VideoStats.fromJson(
                v as Map<String, dynamic>,
                runwayIds: runwayIds,
                coldOpening: treatment && raw['cold_start'] == true,
              ),
            )
            .where((v) => v.id.isNotEmpty && v.videoUrl.isNotEmpty)
            .toList();

        final source = raw['source'] as String? ?? 'unknown';
        final pagination = raw['pagination'] as Map<String, dynamic>?;
        final rawHasMore = raw['has_more'] ?? pagination?['has_more'];
        final rawNextCursor = raw['next_cursor'] ?? pagination?['next_cursor'];
        final hasMore = rawHasMore is bool ? rawHasMore : videos.isNotEmpty;

        return RecommendationsResponse(
          videos: videos,
          source: source,
          hasMore: hasMore,
          nextCursor: rawNextCursor?.toString(),
          rawBody: response.body,
        );
      } else if (response.statusCode == 404) {
        throw FunnelcakeNotFoundException(
          resource: 'Recommendations',
          url: uri.toString(),
        );
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch recommendations',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch recommendations: $e');
    }
  }

  /// Maximum number of pubkeys accepted by `POST /api/users/bulk` per request.
  static const maxProfilesPerBulkRequest = 100;

  static const _maxConcurrentBulkProfileChunks = 4;

  /// Fetches multiple user profiles in bulk.
  ///
  /// [pubkeys] is the list of public keys to fetch. Duplicate pubkeys are
  /// collapsed while preserving order, and lists larger than
  /// [maxProfilesPerBulkRequest] are split into requests of at most
  /// [maxProfilesPerBulkRequest] pubkeys and merged. The requests run a few at
  /// a time, and if any of them fails the whole call throws and discards the
  /// profiles the others returned.
  ///
  /// Returns a [BulkProfilesResponse] with a map of pubkey to
  /// [UserProfileResult]. Users that exist but have no Kind 0 profile are
  /// included as [UserProfileNotPublished] entries, and an account the server
  /// reports as erased as a [UserProfileVanished] one. A pubkey the server
  /// omits entirely — which includes an account with a vanish request still
  /// pending — is simply absent from the map, and a row for a pubkey that was
  /// not requested is dropped.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not
  ///   configured.
  /// - [FunnelcakeException] if pubkeys list is empty.
  /// - [FunnelcakeApiException] if any request fails.
  /// - [FunnelcakeTimeoutException] if any request times out.
  /// - [FunnelcakeException] for other errors.
  Future<BulkProfilesResponse> getBulkProfiles(List<String> pubkeys) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (pubkeys.isEmpty) {
      throw const FunnelcakeException('Pubkeys list cannot be empty');
    }

    final uniquePubkeys = pubkeys
        .map((pubkey) => pubkey.toLowerCase())
        .toSet()
        .toList(growable: false);
    if (uniquePubkeys.length <= maxProfilesPerBulkRequest) {
      return _getBulkProfilesChunk(uniquePubkeys);
    }

    final chunks = <List<String>>[
      for (
        var start = 0;
        start < uniquePubkeys.length;
        start += maxProfilesPerBulkRequest
      )
        uniquePubkeys.sublist(
          start,
          math.min(start + maxProfilesPerBulkRequest, uniquePubkeys.length),
        ),
    ];

    final merged = <String, UserProfileResult>{};
    for (
      var waveStart = 0;
      waveStart < chunks.length;
      waveStart += _maxConcurrentBulkProfileChunks
    ) {
      final waveEnd = math.min(
        waveStart + _maxConcurrentBulkProfileChunks,
        chunks.length,
      );
      final waveResponses = await Future.wait([
        for (var i = waveStart; i < waveEnd; i++)
          _getBulkProfilesChunk(chunks[i]),
      ]);
      for (final response in waveResponses) {
        merged.addAll(response.profiles);
      }
    }

    return BulkProfilesResponse(profiles: merged);
  }

  Future<BulkProfilesResponse> _getBulkProfilesChunk(
    List<String> pubkeys,
  ) async {
    final uri = Uri.parse('$_baseUrl/api/users/bulk');

    try {
      final response = await _post(uri, body: {'pubkeys': pubkeys});

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final usersData = data['users'] as List<dynamic>? ?? [];
        // A row for a pubkey this request did not ask for is dropped, so it
        // cannot overwrite the row another chunk returned for that pubkey.
        final requested = pubkeys.toSet();

        final result = <String, UserProfileResult>{};
        for (final user in usersData) {
          if (user is Map<String, dynamic>) {
            final pubkey = user['pubkey']?.toString();
            if (pubkey == null || pubkey.isEmpty) continue;
            if (!requested.contains(pubkey)) continue;

            final profileJson = user['profile'] as Map<String, dynamic>?;
            final socialJson = user['social'] as Map<String, dynamic>?;
            final statsJson = user['stats'] as Map<String, dynamic>?;
            final engagementJson = user['engagement'] as Map<String, dynamic>?;
            final hasVanishRequest = user['has_vanish_request'] == true;
            final ogDivinerValue = user['is_og_diviner'];
            final isOgDiviner = ogDivinerValue is bool ? ogDivinerValue : null;

            // Same contract as getUserProfile: the flag alone is historical,
            // while flag + null profile is the suppressed/deleted-account shape.
            if (hasVanishRequest && profileJson == null) {
              result[pubkey] = UserProfileVanished(pubkey: pubkey);
              continue;
            }

            final social = socialJson != null
                ? ProfileSocialData.fromJson(socialJson)
                : null;
            final stats = statsJson != null
                ? ProfileStatsData.fromJson(statsJson)
                : null;
            final engagement = engagementJson != null
                ? ProfileEngagementData.fromJson(engagementJson)
                : null;

            if (profileJson != null &&
                (profileJson['name'] != null ||
                    profileJson['display_name'] != null)) {
              result[pubkey] = UserProfileFound(
                profile: UserProfileData.fromJson(pubkey, profileJson),
                social: social,
                stats: stats,
                engagement: engagement,
                isOgDiviner: isOgDiviner,
              );
            } else {
              // User exists in Funnelcake but has no Kind 0 profile event.
              result[pubkey] = UserProfileNotPublished(
                pubkey: pubkey,
                social: social,
                stats: stats,
                engagement: engagement,
                isOgDiviner: isOgDiviner,
              );
            }
          }
        }

        return BulkProfilesResponse(profiles: result);
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch bulk profiles',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch bulk profiles: $e');
    }
  }

  /// The most event IDs or coordinates one `POST /api/videos/bulk` takes.
  static const maxVideosPerBulkRequest = 100;

  /// The server's UTF-8 byte limit for a bulk video coordinate's d-tag.
  static const maxVideoCoordinateDTagBytes = 4096;

  /// Fetches the video rows for [eventIds] in one request, including each
  /// row's archive verdict (`verified_archive` and
  /// `archive_provenance_available`).
  ///
  /// Ids the server has no row for are left out of the result.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeException] if [eventIds] is empty or longer than
  ///   [maxVideosPerBulkRequest], or for other errors.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  Future<List<VideoStats>> getVideosByIds(List<String> eventIds) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }
    if (eventIds.isEmpty) {
      throw const FunnelcakeException('Event IDs list cannot be empty');
    }
    if (eventIds.length > maxVideosPerBulkRequest) {
      throw const FunnelcakeException(
        'Event IDs list exceeds $maxVideosPerBulkRequest',
      );
    }

    return _getBulkVideos({'event_ids': eventIds});
  }

  /// Resolves up to [maxVideosPerBulkRequest] exact video coordinates to
  /// their current visible revisions, including engagement counts.
  /// Coordinates the server cannot resolve are omitted from the result.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeException] if [addresses] is empty or longer than
  ///   [maxVideosPerBulkRequest], or for other errors.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  Future<List<VideoStats>> getVideosByCoordinates(List<AId> addresses) async {
    if (!isAvailable) throw const FunnelcakeNotConfiguredException();
    if (addresses.isEmpty || addresses.length > maxVideosPerBulkRequest) {
      throw const FunnelcakeException('Invalid bulk video coordinate count');
    }
    return _getBulkVideos({
      'coordinates': [
        for (final address in addresses)
          {
            'kind': address.kind,
            'pubkey': address.pubkey,
            'd_tag': address.dTag,
          },
      ],
    });
  }

  Future<List<VideoStats>> _getBulkVideos(Map<String, dynamic> body) async {
    final uri = Uri.parse('$_baseUrl/api/videos/bulk');

    try {
      final response = await _post(uri, body: body);
      if (response.statusCode != 200) {
        throw FunnelcakeApiException(
          message: 'Failed to fetch videos in bulk',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final videos = data['videos'] as List<dynamic>? ?? const [];
      return [
        for (final video in videos)
          if (video is Map<String, dynamic>) VideoStats.fromJson(video),
      ];
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch videos in bulk: $e');
    }
  }

  /// Fetches video stats for multiple videos in bulk.
  ///
  /// [eventIds] is the list of Nostr event IDs to fetch stats for.
  ///
  /// Returns a [BulkVideoStatsResponse] with a map of event ID to
  /// stats.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not
  ///   configured.
  /// - [FunnelcakeException] if eventIds list is empty.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<BulkVideoStatsResponse> getBulkVideoStats(
    List<String> eventIds,
  ) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (eventIds.isEmpty) {
      throw const FunnelcakeException('Event IDs list cannot be empty');
    }

    final uri = Uri.parse('$_baseUrl/api/videos/stats/bulk');

    try {
      final response = await _post(uri, body: {'event_ids': eventIds});

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final result = <String, BulkVideoStatsEntry>{};
        final statsData = data['stats'];

        if (statsData is List) {
          for (final stat in statsData) {
            if (stat is Map) {
              final statMap = Map<String, dynamic>.from(stat);
              final entry = BulkVideoStatsEntry.fromJson(statMap);
              if (entry.eventId.isNotEmpty) {
                result[entry.eventId] = entry;
              }
            }
          }
        } else if (statsData is Map) {
          for (final mapEntry in statsData.entries) {
            final eventId = mapEntry.key.toString();
            final value = mapEntry.value;
            if (value is Map) {
              final statMap = Map<String, dynamic>.from(value);
              final entry = BulkVideoStatsEntry.fromJson({
                'event_id': statMap['event_id'] ?? eventId,
                ...statMap,
              });
              if (entry.eventId.isNotEmpty) {
                result[entry.eventId] = entry;
              }
            }
          }
        }

        return BulkVideoStatsResponse(stats: result);
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch bulk video stats',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch bulk video stats: $e');
    }
  }

  /// Fetches content categories with video counts.
  ///
  /// [limit] is the maximum number of categories (defaults to 50).
  /// [offset] is the pagination offset (defaults to 0).
  /// [query] is an optional case-insensitive substring filter.
  ///
  /// Returns a list of [VideoCategory] objects.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<List<VideoCategory>> getCategories({
    int limit = 50,
    int offset = 0,
    String? query,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final queryParams = <String, String>{
      'limit': limit.toString(),
      'offset': offset.toString(),
    };
    if (query != null && query.isNotEmpty) {
      queryParams['q'] = query;
    }

    final uri = Uri.parse(
      '$_baseUrl/api/categories',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final (:items, hasMore: _, nextCursor: _) = _unwrapListResponse(
          jsonDecode(response.body),
        );
        return items
            .map((item) => VideoCategory.fromJson(item as Map<String, dynamic>))
            .toList();
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch categories',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch categories: $e');
    }
  }

  /// Fetches videos filtered by category.
  ///
  /// [category] is the category name (e.g., "music", "comedy").
  /// [limit] is the maximum number of videos (defaults to 50).
  /// [before] is an optional Unix timestamp cursor for pagination.
  /// [sort] is the sort order (defaults to "trending").
  ///
  /// Returns a list of [VideoStats] objects.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeException] if the category is empty.
  /// - [FunnelcakeApiException] if the request fails.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<List<VideoStats>> getVideosByCategory({
    required String category,
    int limit = 50,
    int? before,
    String sort = 'trending',
    String? platform,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    if (category.isEmpty) {
      throw const FunnelcakeException('Category cannot be empty');
    }

    final queryParams = _videoQueryParameters({
      'category': category.toLowerCase(),
      'sort': sort,
      'limit': limit.toString(),
    });
    if (before != null) {
      queryParams['before'] = before.toString();
    }
    if (platform != null) {
      queryParams['platform'] = platform;
    }

    final uri = Uri.parse(
      '$_baseUrl/api/videos',
    ).replace(queryParameters: queryParams);

    try {
      final response = await _get(uri);

      if (response.statusCode == 200) {
        final (:items, hasMore: _, nextCursor: _) = _unwrapListResponse(
          jsonDecode(response.body),
        );

        return items
            .map((v) => VideoStats.fromJson(v as Map<String, dynamic>))
            .where((v) => v.id.isNotEmpty && v.videoUrl.isNotEmpty)
            .toList();
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch videos by category',
          statusCode: response.statusCode,
          url: uri.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch videos by category: $e');
    }
  }

  /// The address of the account's hidden videos, for signing the request.
  ///
  /// Without [limit] and [cursor] it is also the address the switch is sent
  /// to.
  Uri privateVideosUri({required String pubkey, int? limit, String? cursor}) {
    final uri = Uri.parse('$_baseUrl/api/users/$pubkey/private-videos');
    if (limit == null && cursor == null) return uri;
    return uri.replace(
      queryParameters: {'limit': ?limit?.toString(), 'cursor': ?cursor},
    );
  }

  /// The body that hides the video [dTag] from others, or shows it again.
  ///
  /// The caller signs exactly this string, so both use the one encoding.
  static String buildPrivateVideoBody({
    required String dTag,
    required bool isPrivate,
  }) => jsonEncode({'d_tag': dTag, 'private': isPrivate});

  /// Fetches a page of the videos the signed-in account hides from others.
  ///
  /// [requestUri] comes from [privateVideosUri], and [authHeaders] carry the
  /// NIP-98 token signed for it.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeApiException] if the request fails with a non-success status.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<PrivateVideosResponse> getPrivateVideos({
    required Uri requestUri,
    required Map<String, String> authHeaders,
  }) => _sendPrivateVideosRequest(
    requestUri,
    (headers) => _httpClient.get(requestUri, headers: headers),
    authHeaders: authHeaders,
    action: 'fetch private videos',
    parse: PrivateVideosResponse.fromJson,
  );

  /// Hides one of the account's posted videos from others, or shows it again.
  ///
  /// [body] comes from [buildPrivateVideoBody]. Returns how long caches may
  /// still answer the old way. Repeating a request is safe.
  ///
  /// Throws the same exceptions as [getPrivateVideos].
  Future<Duration> setPrivateVideo({
    required Uri requestUri,
    required String body,
    required Map<String, String> authHeaders,
  }) => _sendPrivateVideosRequest(
    requestUri,
    (headers) => _httpClient.put(
      requestUri,
      headers: {...headers, 'Content-Type': 'application/json'},
      body: body,
    ),
    authHeaders: authHeaders,
    action: 'change video visibility',
    parse: (json) => Duration(
      seconds: (json['effective_within_seconds'] as num?)?.toInt() ?? 0,
    ),
  );

  /// The address a video that was never posted is kept at, for signing the
  /// request. With [dTag] it names the kept video to forget.
  Uri privatePostsUri({required String pubkey, String? dTag}) => Uri.parse(
    '$_baseUrl/api/users/$pubkey/private-posts'
    '${dTag == null ? '' : '/${Uri.encodeComponent(dTag)}'}',
  );

  /// Keeps a signed video post for its author alone, without publishing it.
  ///
  /// [body] is the signed event as JSON, and [authHeaders] are signed for
  /// exactly that string. Repeating a request replaces the kept post.
  ///
  /// Throws the same exceptions as [getPrivateVideos].
  Future<void> keepPrivatePost({
    required Uri requestUri,
    required String body,
    required Map<String, String> authHeaders,
  }) => _sendPrivateVideosRequest(
    requestUri,
    (headers) => _httpClient.put(
      requestUri,
      headers: {...headers, 'Content-Type': 'application/json'},
      body: body,
    ),
    authHeaders: authHeaders,
    action: 'keep a private post',
    parse: (_) {},
  );

  /// Forgets a kept post. Repeating a request is safe.
  ///
  /// Throws the same exceptions as [getPrivateVideos].
  Future<void> forgetPrivatePost({
    required Uri requestUri,
    required Map<String, String> authHeaders,
  }) => _sendPrivateVideosRequest(
    requestUri,
    (headers) => _httpClient.delete(requestUri, headers: headers),
    authHeaders: authHeaders,
    action: 'forget a private post',
    parse: (_) {},
  );

  Future<T> _sendPrivateVideosRequest<T>(
    Uri uri,
    Future<http.Response> Function(Map<String, String> headers) send, {
    required Map<String, String> authHeaders,
    required String action,
    required T Function(Map<String, dynamic> json) parse,
  }) async {
    if (!isAvailable) throw const FunnelcakeNotConfiguredException();
    try {
      final response = await send({
        'Accept': 'application/json',
        ...buildDivineClientHeaders(appVersion: _appVersion),
        ...authHeaders,
      }).timeout(_timeout);
      if (response.statusCode != 200) {
        throw FunnelcakeApiException(
          message: 'Failed to $action',
          statusCode: response.statusCode,
          url: uri.toString(),
          responseBody: response.body,
          diagnosticHeaders: _diagnosticHeaders(response),
        );
      }
      return parse(jsonDecode(response.body) as Map<String, dynamic>);
    } on TimeoutException {
      throw FunnelcakeTimeoutException(uri.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to $action: $e', cause: e);
    }
  }

  /// Fetches notifications for a user from the relay REST API.
  ///
  /// Uses NIP-98 authentication. The [cursor] parameter enables pagination
  /// via the `before` query param and optional `before_id` tiebreaker.
  /// The [authHeaders] parameter allows the caller to provide pre-built
  /// NIP-98 auth headers.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeApiException] if the request fails with a non-success status.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<NotificationResponse> getNotifications({
    required String pubkey,
    int limit = 50,
    String? cursor,
    String? cursorId,
    List<String>? types,
    Uri? requestUri,
    Map<String, String>? authHeaders,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final url =
        requestUri ??
        notificationsUri(
          pubkey: pubkey,
          limit: limit,
          cursor: cursor,
          cursorId: cursorId,
          types: types,
        );

    try {
      final response = await _httpClient
          .get(
            url,
            headers: {
              'Accept': 'application/json',
              ...buildDivineClientHeaders(appVersion: _appVersion),
              ...?authHeaders,
            },
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return NotificationResponse.fromJson(json);
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to fetch notifications',
          statusCode: response.statusCode,
          url: url.toString(),
          responseBody: response.body,
          diagnosticHeaders: _diagnosticHeaders(response),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(url.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to fetch notifications: $e');
    }
  }

  /// Marks notifications as read for a user.
  ///
  /// Pass [notificationIds] to mark specific notifications, or omit to
  /// mark all as read. The [authHeaders] parameter allows the caller to
  /// provide pre-built NIP-98 auth headers.
  ///
  /// A `200 OK` response with `success: false` is treated as an API
  /// failure and throws [FunnelcakeApiException] (with `statusCode: 200`
  /// and the server-provided `error` text in the message) so the
  /// repository rollback path fires consistently with the HTTP-error
  /// case.
  ///
  /// Throws:
  /// - [FunnelcakeNotConfiguredException] if the API is not configured.
  /// - [FunnelcakeApiException] if the request fails with a non-success
  ///   status, or returns `200` with `success: false`.
  /// - [FunnelcakeTimeoutException] if the request times out.
  /// - [FunnelcakeException] for other errors.
  Future<MarkReadResponse> markNotificationsRead({
    required String pubkey,
    List<String>? notificationIds,
    Map<String, String>? authHeaders,
  }) async {
    if (!isAvailable) {
      throw const FunnelcakeNotConfiguredException();
    }

    final url = notificationsReadUri(pubkey: pubkey);

    final payload = buildMarkNotificationsReadBody(
      notificationIds: notificationIds,
    );

    try {
      final response = await _httpClient
          .post(
            url,
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              ...buildDivineClientHeaders(appVersion: _appVersion),
              ...?authHeaders,
            },
            body: payload,
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final result = MarkReadResponse.fromJson(json);
        if (!result.success) {
          final detail = result.error;
          throw FunnelcakeApiException(
            message: detail != null && detail.isNotEmpty
                ? 'Mark notifications read rejected by server: $detail'
                : 'Mark notifications read rejected by server',
            statusCode: 200,
            url: url.toString(),
          );
        }
        return result;
      } else {
        throw FunnelcakeApiException(
          message: 'Failed to mark notifications as read',
          statusCode: response.statusCode,
          url: url.toString(),
        );
      }
    } on TimeoutException {
      throw FunnelcakeTimeoutException(url.toString());
    } on FunnelcakeException {
      rethrow;
    } catch (e) {
      throw FunnelcakeException('Failed to mark notifications as read: $e');
    }
  }

  /// Stops all further GET attempts, and closes the HTTP client if it was
  /// created internally.
  ///
  /// The owner of an injected client still closes that client itself.
  void dispose() {
    _isDisposed = true;
    if (_ownsHttpClient) {
      _httpClient.close();
    }
  }
}
