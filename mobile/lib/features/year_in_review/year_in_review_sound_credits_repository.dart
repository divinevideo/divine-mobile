// ABOUTME: Resolves available legacy sound credits without changing clip audio.

import 'dart:async';

import 'package:models/models.dart' show AudioEvent, soundCreditLine;
import 'package:openvine/features/year_in_review/year_in_review_repository.dart'
    show yearInReviewHighlightLimit;
import 'package:unified_logger/unified_logger.dart';

/// Best-effort metadata for uncredited event references. The existing sound
/// repository owns event lookup and parsing; the shared model owns credit text.
class YearInReviewSoundCreditsRepository {
  YearInReviewSoundCreditsRepository({
    required Future<AudioEvent?> Function(String) loadSound,
    Duration timeout = const Duration(seconds: 3),
  }) : _loadSound = loadSound,
       _timeout = timeout;

  static final _eventId = RegExp(r'^[0-9a-fA-F]{64}$');
  final Future<AudioEvent?> Function(String) _loadSound;
  final Duration _timeout;

  /// Resolves at most one recap's unique references, concurrently and within
  /// [_timeout]. Missing, failed or mismatched lookups leave the original
  /// reference intact. Cancellation discards late answers without blocking close.
  Future<Map<String, String>> resolve(
    Iterable<String> eventIds, {
    Future<void>? cancelled,
  }) async {
    final ids = eventIds
        .where(_eventId.hasMatch)
        .map((id) => id.toLowerCase())
        .toSet()
        .take(yearInReviewHighlightLimit);
    var stopped = false;
    final resolution =
        Future.wait([
          for (final id in ids)
            () async {
              try {
                final sound = await _loadSound(id).timeout(_timeout);
                if (stopped || sound == null || sound.id.toLowerCase() != id) {
                  return null;
                }
                final line = soundCreditLine(
                  sound,
                  includeOptionalAttribution: true,
                );
                return line == null ? null : MapEntry(id, line);
              } on Object catch (error, stackTrace) {
                if (!stopped) {
                  Log.warning(
                    'Recap sound credit lookup failed for $id',
                    name: 'YearInReviewSoundCreditsRepository',
                    category: .video,
                    error: error.runtimeType,
                    stackTrace: stackTrace,
                  );
                }
                return null;
              }
            }(),
        ]).then(
          (entries) => Map<String, String>.unmodifiable({
            for (final entry in entries.nonNulls) entry.key: entry.value,
          }),
        );
    if (cancelled == null) return resolution;
    return Future.any([
      resolution,
      cancelled.then((_) {
        stopped = true;
        return const <String, String>{};
      }),
    ]);
  }
}
