// ABOUTME: Where a sound hits and how fast it beats, read once and kept, so a
// ABOUTME: music loop can snap to its beat without reading the sound again.

import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:openvine/utils/beat_detection.dart';

/// What snapping a music loop to the beat needs to know of a sound: where it
/// hits, and how fast it beats.
class SoundRhythm extends Equatable {
  /// Creates the rhythm of a sound read as far as [isComplete] says.
  const SoundRhythm({
    required this.onsets,
    this.tempo,
    this.isComplete = false,
    this.length,
  });

  /// Reads a rhythm [toJson] wrote. Throws [FormatException] when [json] is
  /// not one.
  factory SoundRhythm.fromJson(String json) {
    final map = jsonDecode(json);
    if (map is! Map<String, dynamic> || map['version'] != _version) {
      throw const FormatException('Not a sound rhythm');
    }
    final onsets = map['onsetsUs'];
    final beat = map['beatUs'];
    final confidence = map['confidence'];
    if (onsets is! List) throw const FormatException('No onsets');
    return SoundRhythm(
      onsets: List.unmodifiable([
        for (final onset in onsets) Duration(microseconds: onset as int),
      ]),
      tempo: beat is int && confidence is num
          ? BeatTempo(
              beat: Duration(microseconds: beat),
              confidence: confidence.toDouble(),
            )
          : null,
      isComplete: map['complete'] == true,
      length: switch (map['lengthUs']) {
        final int length => Duration(microseconds: length),
        _ => null,
      },
    );
  }

  /// The rhythm of a sound nothing has been read of yet.
  static const none = SoundRhythm(onsets: []);

  static const _version = 1;

  /// Where the sound hits, from its start, in order: where a loop can start.
  final List<Duration> onsets;

  /// How fast the sound beats, or `null` when nothing read of it so far
  /// beats at all.
  final BeatTempo? tempo;

  /// Whether the whole sound has been read; before that, [onsets] covers only
  /// the stretches read so far.
  final bool isComplete;

  /// How long the sound is, as far as its file says, or `null` when that is
  /// not known. A sound can claim to be longer than its file is.
  final Duration? length;

  /// How long one beat lasts, or `null` when the sound does not beat steadily
  /// enough to snap a loop's length to it.
  Duration? get steadyBeat {
    final tempo = this.tempo;
    return tempo != null && tempo.isSteady ? tempo.beat : null;
  }

  /// The rhythm as JSON, for [SoundRhythm.fromJson].
  String toJson() => jsonEncode({
    'version': _version,
    'onsetsUs': [for (final onset in onsets) onset.inMicroseconds],
    if (tempo case final tempo?) ...{
      'beatUs': tempo.beat.inMicroseconds,
      'confidence': tempo.confidence,
    },
    'complete': isComplete,
    if (length case final length?) 'lengthUs': length.inMicroseconds,
  });

  @override
  List<Object?> get props => [onsets, tempo, isComplete, length];
}
