// ABOUTME: Resolves available legacy sound credits without changing clip audio.

import 'dart:async';

import 'package:models/models.dart' show AudioEvent, soundCreditLine;
import 'package:openvine/features/year_in_review/year_in_review_repository.dart'
    show yearInReviewHighlightLimit;
import 'package:openvine/utils/string_utils.dart';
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

  /// A sound event's labels are written by whoever published it, and end up
  /// painted into the creator's video and signed into their caption. Control
  /// and bidi characters are dropped. Whole labels and links are retained
  /// only when the complete line fits; otherwise the event reference remains.
  static const maxLineLength = 300;
  // Controls, and the bidi marks, embeddings, overrides and isolates that can
  // reorder the rest of a line. Joiners stay: emoji and scripts need them.
  static final _unsafeCharacters = RegExp(
    r'[\p{Cc}\u061C\u200E\u200F\u202A-\u202E\u2066-\u2069]',
    unicode: true,
  );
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
                if (stopped || sound == null) return null;
                // The sound repository wraps a video's original audio in a
                // local AudioEvent whose id is prefixed with video_.
                final returnedId = sound.id.toLowerCase();
                if (returnedId != id && returnedId != 'video_$id') return null;
                final cleaned = sound.copyWith(
                  title: _label(sound.title),
                  creatorName: _label(sound.creatorName),
                  licenseName: _label(sound.licenseName),
                );
                final line = soundCreditLine(
                  cleaned,
                  includeOptionalAttribution: true,
                );
                return line == null || line.length > maxLineLength
                    ? null
                    : MapEntry(id, line);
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

  /// An empty label clears the field rather than keeping the original.
  static String? _label(String? value) {
    if (value == null) return null;
    final label = value.replaceAll(_unsafeCharacters, ' ').trim();
    // Ignore invisible-only labels without removing meaningful script/emoji joiners.
    return StringUtils.removeBlankLines(label).isEmpty ? '' : label;
  }
}
