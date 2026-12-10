// ABOUTME: Loads an account's dated recap and resolves its ranked video references.

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:models/models.dart';

const yearInReviewHighlightLimit = 10;

class YearInReviewRecap {
  const YearInReviewRecap({
    required this.lastDay,
    required this.posts,
    required this.uniqueViewers,
    required this.comments,
    required this.likes,
    required this.videos,
    this.viewerStatsStart,
  });

  final DateTime lastDay;
  final int posts;
  final int? uniqueViewers;
  final int? comments;
  final int? likes;
  final DateTime? viewerStatsStart;

  /// Currently visible posts in descending rank, highest liked first.
  final List<VideoEvent> videos;
}

class YearInReviewLoadException implements Exception {
  const YearInReviewLoadException([this.statusCode]);

  final int? statusCode;

  @override
  String toString() => 'YearInReviewLoadException($statusCode)';
}

class YearInReviewRepository {
  YearInReviewRepository({
    required Uri baseUri,
    required http.Client client,
    required Future<String?> Function(Uri uri, String owner) authorize,
    required Future<List<VideoEvent>> Function(List<String> ids) loadVideos,
  }) : _baseUri = baseUri,
       _client = client,
       _authorize = authorize,
       _loadVideos = loadVideos;

  static final _eventId = RegExp(r'^[a-f0-9]{64}$');
  static const _timeout = Duration(seconds: 20);

  final Uri _baseUri;
  final http.Client _client;
  final Future<String?> Function(Uri uri, String owner) _authorize;
  final Future<List<VideoEvent>> Function(List<String> ids) _loadVideos;

  Future<YearInReviewRecap> load({
    required String owner,
    required int year,
  }) async {
    if (!_eventId.hasMatch(owner)) throw const YearInReviewLoadException();
    final uri = _baseUri
        .resolve('/api/users/$owner/year-in-review')
        .replace(
          queryParameters: {'year': '$year'},
        );
    final header = await _authorize(uri, owner);
    if (header == null) throw const YearInReviewLoadException(401);
    final request = http.Request('GET', uri)..followRedirects = false;
    request.headers['Authorization'] = header;
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(_timeout);
    if (response.statusCode != 200) {
      throw YearInReviewLoadException(response.statusCode);
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid recap response');
    }
    final end = _utcDate(decoded['period_end']);
    final start = _utcDate(decoded['period_start']);
    final ids = decoded['video_ids'];
    final posts = _metric(decoded['posts']);
    if (start != DateTime.utc(year) ||
        end == null ||
        !end.isAfter(start!) ||
        end.isAfter(DateTime.utc(year + 1)) ||
        posts == null ||
        ids is! List<Object?> ||
        ids.length > yearInReviewHighlightLimit ||
        ids.any((id) => id is! String || !_eventId.hasMatch(id))) {
      throw const FormatException('Invalid recap period, count, or video IDs');
    }
    final rankedIds = ids.cast<String>().toSet().toList(growable: false);
    final videos = rankedIds.isEmpty
        ? const <VideoEvent>[]
        : await _loadVideos(rankedIds).timeout(_timeout);
    final eligible = {
      for (final video in videos)
        if (video.pubkey == owner &&
            !video.countsAsArchiveVine &&
            !video.shouldShowWarning &&
            video.contentWarningLabels.isEmpty &&
            video.moderationLabels.isEmpty &&
            video.clipSourceCredits.every(
              (credit) => credit.authorPubkey == owner,
            ) &&
            yearInReviewSource(video) != null)
          video.id: video,
    };
    return YearInReviewRecap(
      lastDay: end.subtract(const Duration(days: 1)),
      posts: posts,
      uniqueViewers: _metric(decoded['unique_viewers']),
      comments: _metric(decoded['comments']),
      likes: _metric(decoded['likes']),
      viewerStatsStart: _utcDate(decoded['viewer_stats_start']),
      videos: List.unmodifiable(rankedIds.map((id) => eligible[id]).nonNulls),
    );
  }

  static int? _metric(Object? value) {
    if (value == null || value is int && value >= 0) return value as int?;
    throw const FormatException('Invalid recap metric');
  }

  static DateTime? _utcDate(Object? value) {
    if (value == null) return null;
    final parsed = value is String ? DateTime.tryParse(value) : null;
    if (parsed == null ||
        !parsed.isUtc ||
        parsed != DateTime.utc(parsed.year, parsed.month, parsed.day)) {
      throw const FormatException('Invalid recap date');
    }
    return parsed;
  }
}

/// The native recap encoder needs a progressive HTTPS source.
Uri? yearInReviewSource(VideoEvent video) {
  final url = Uri.tryParse(video.videoUrl ?? '');
  if (url == null ||
      url.scheme != 'https' ||
      url.host.isEmpty ||
      url.userInfo.isNotEmpty ||
      url.path.toLowerCase().endsWith('.m3u8')) {
    return null;
  }
  return url;
}
