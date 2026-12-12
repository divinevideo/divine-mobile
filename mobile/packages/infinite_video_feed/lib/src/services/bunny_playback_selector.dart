import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:infinite_video_feed/src/utils/canonical_divine_url.dart';
import 'package:models/models.dart';

/// Internal marker thrown by `_fetch` for 5xx responses so failure tracking
/// happens solely after `Future.timeout` settles, never from a late-settling
/// orphaned request.
class _BunnyPlaybackServerFailure implements Exception {
  const _BunnyPlaybackServerFailure();
}

/// The canonical policy endpoint denied playback.
class BunnyPlaybackDenied implements Exception {
  /// Constructs a policy denial without carrying request or user data.
  const BunnyPlaybackDenied();

  @override
  String toString() => 'HTTP 404 playback denied';
}

/// Selects verified public equivalents without changing signed event URLs.
/// The caller owns the HTTP client. Viewer credentials are never sent.
class BunnyPlaybackSelector {
  /// Creates a bounded selector. Successful choices expire after 30 seconds.
  BunnyPlaybackSelector({
    required http.Client client,
    DateTime Function()? now,
    Duration timeout = const Duration(seconds: 1),
  }) : _client = client,
       _now = now ?? DateTime.now,
       _timeout = timeout;

  final http.Client _client;
  final DateTime Function() _now;
  final Duration _timeout;
  final _cache = <String, ({DateTime expires, Set<String> paths})>{};
  final _pending = <String, Future<Set<String>?>>{};

  // Each new video waits for its lookup, so an outage would otherwise cost the
  // full timeout per swipe. divine-web uses the same limits.
  static const _maxConsecutiveFailures = 3;
  static const _pauseAfterFailures = Duration(seconds: 30);
  int _consecutiveFailures = 0;
  DateTime? _pausedUntil;

  /// Returns only server-approved, same-parent top-level media paths.
  /// Service/configuration failures preserve canonical playback; denials throw.
  ///
  /// Pass [opensCachedBytes] when the caller will play bytes from disk without
  /// the server's say. Those lookups are never skipped for the pause or the
  /// concurrency bound, so a denial still blocks a cached copy.
  Future<Set<String>> select(
    VideoEvent video, {
    bool opensCachedBytes = false,
  }) async {
    final path = bunnyProgressivePath(video.videoUrl);
    if (path == null) return const {};
    final parent = path.substring(1, 65);
    final cached = _cache[parent];
    if (cached != null && _now().isBefore(cached.expires)) return cached.paths;
    final pending = _pending[parent];
    if (pending != null) return (await pending) ?? const {};
    if (!opensCachedBytes) {
      final pausedUntil = _pausedUntil;
      if (pausedUntil != null && _now().isBefore(pausedUntil)) return const {};
      if (_pending.length >= 8) return const {};
    }
    final request = _fetch(parent);
    _pending[parent] = request;
    try {
      final paths = await request;
      if (paths != null) {
        if (_cache.length >= 256) _cache.remove(_cache.keys.first);
        _cache[parent] = (
          expires: _now().add(const Duration(seconds: 30)),
          paths: paths,
        );
      }
      return paths ?? const {};
    } finally {
      unawaited(_pending.remove(parent));
    }
  }

  void _recordAnswer() {
    _consecutiveFailures = 0;
    _pausedUntil = null;
  }

  void _recordFailure() {
    _consecutiveFailures++;
    if (_consecutiveFailures >= _maxConsecutiveFailures) {
      _pausedUntil = _now().add(_pauseAfterFailures);
    }
  }

  Future<Set<String>?> _fetch(String parent) async {
    final abort = Completer<void>();
    Future<Set<String>?> fetch() async {
      final request = http.AbortableRequest(
        'GET',
        Uri.https('media.divine.video', '/api/bunny-playback/$parent'),
        abortTrigger: abort.future,
      )..followRedirects = false;
      final response = await _client.send(request);
      if (response.statusCode != 200) {
        await response.stream.listen(null).cancel();
        if (const {401, 403, 404}.contains(response.statusCode)) {
          throw const BunnyPlaybackDenied();
        }
        if (response.statusCode >= 500) {
          throw const _BunnyPlaybackServerFailure();
        }
        return null;
      }
      final bytes = <int>[];
      await for (final chunk in response.stream) {
        if (bytes.length + chunk.length > 8192) return null;
        bytes.addAll(chunk);
      }
      final body = jsonDecode(utf8.decode(bytes));
      if (body is! Map<String, dynamic> ||
          body['version'] != 1 ||
          body['host'] != bunnyPlaybackHost ||
          body['paths'] is! List) {
        return null;
      }
      final paths = body['paths'] as List<dynamic>;
      if (paths.length > 4) return null;
      final allowed = {
        '/$parent',
        '/$parent/720p.mp4',
        '/$parent/480p.mp4',
        '/$parent/hls/master.m3u8',
      };
      if (paths.any((path) => path is! String || !allowed.contains(path))) {
        return null;
      }
      return Set<String>.unmodifiable(paths.cast<String>());
    }

    try {
      final result = await fetch().timeout(_timeout);
      if (result != null) {
        _recordAnswer();
        return result;
      }
      return null;
    } on BunnyPlaybackDenied {
      _recordAnswer();
      rethrow;
    } on Object {
      _recordFailure();
      return null;
    } finally {
      abort.complete();
    }
  }
}
