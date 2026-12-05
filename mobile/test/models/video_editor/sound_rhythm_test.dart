import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/sound_rhythm.dart';
import 'package:openvine/utils/beat_detection.dart';

Duration _ms(int milliseconds) => Duration(milliseconds: milliseconds);

void main() {
  group(SoundRhythm, () {
    group('steadyBeat', () {
      test('is the beat of a steady tempo', () {
        final rhythm = SoundRhythm(
          onsets: const [],
          tempo: BeatTempo(beat: _ms(500), confidence: 0.8),
        );

        expect(rhythm.steadyBeat, equals(_ms(500)));
      });

      test('is nothing for an unsteady tempo or none', () {
        final unsteady = SoundRhythm(
          onsets: const [],
          tempo: BeatTempo(beat: _ms(500), confidence: 0.1),
        );

        expect(unsteady.steadyBeat, isNull);
        expect(SoundRhythm.none.steadyBeat, isNull);
      });
    });

    group('toJson', () {
      test('reads back as the same rhythm', () {
        final rhythm = SoundRhythm(
          onsets: [_ms(250), const Duration(microseconds: 750123)],
          tempo: const BeatTempo(
            beat: Duration(microseconds: 468750),
            confidence: 0.94,
          ),
          isComplete: true,
          length: const Duration(seconds: 30),
        );

        expect(SoundRhythm.fromJson(rhythm.toJson()), equals(rhythm));
      });

      test('reads back a rhythm with no tempo', () {
        final rhythm = SoundRhythm(onsets: [_ms(100)]);

        expect(SoundRhythm.fromJson(rhythm.toJson()), equals(rhythm));
      });
    });

    group('fromJson', () {
      test('rejects a rhythm written by another version', () {
        final json = jsonEncode({'version': 2, 'onsetsUs': <int>[]});

        expect(() => SoundRhythm.fromJson(json), throwsFormatException);
      });

      test('rejects a rhythm without onsets', () {
        final json = jsonEncode({'version': 1});

        expect(() => SoundRhythm.fromJson(json), throwsFormatException);
      });
    });
  });
}
