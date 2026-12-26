import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/utils/beat_detection.dart';

import '../helpers/audio_samples.dart';

Duration _ms(int milliseconds) => Duration(milliseconds: milliseconds);

/// How far [found] lies from [expected], at the worst hit.
Duration _worstMiss(List<Duration> found, List<Duration> expected) {
  expect(found, hasLength(expected.length));
  var worst = Duration.zero;
  for (var i = 0; i < found.length; i++) {
    final miss = (found[i] - expected[i]).abs();
    if (miss > worst) worst = miss;
  }
  return worst;
}

void main() {
  group('detectBeats', () {
    for (final bpm in [90, 120, 150]) {
      test('fires on every kick of a drum loop at $bpm beats a minute, not on '
          'the hi-hats between', () {
        final beat = _ms(60000 ~/ bpm);
        final samples = silentAudio(const Duration(seconds: 6));
        final kicks = <Duration>[];
        for (var at = _ms(250); at < _ms(5800); at += beat) {
          kicks.add(at);
          addKick(samples, at);
          addHiHat(samples, at + beat ~/ 2);
        }

        final beats = detectBeats(samples, sampleRate: testSampleRate);

        expect(_worstMiss(beats, kicks), lessThanOrEqualTo(_ms(10)));
      });
    }

    test('places beats without drift at 44.1 kHz, where a frame is not a '
        'whole 5 ms', () {
      const rate = 44100;
      final samples = Float32List(9 * rate);
      final kicks = [_ms(1000), _ms(4000), _ms(8000)];
      for (final kick in kicks) {
        final start = kick.inMicroseconds * rate ~/ 1000000;
        for (var i = 0; i < rate * 0.4 && start + i < samples.length; i++) {
          final time = i / rate;
          samples[start + i] =
              0.9 * math.exp(-time / 0.08) * math.sin(2 * math.pi * 60 * time);
        }
      }

      final beats = detectBeats(samples, sampleRate: rate);

      expect(_worstMiss(beats, kicks), lessThanOrEqualTo(_ms(5)));
    });

    test('fires on the words of a countdown, not on the crackle between '
        'them', () {
      // A crackle is as sudden as a word, but over in a moment: it rises far
      // less, and fades into the words around it.
      final samples = silentAudio(_ms(4500));
      addNoise(samples);
      for (var at = _ms(50); at < _ms(4500); at += _ms(130)) {
        addCrackle(samples, at);
      }
      final words = [_ms(300), _ms(1500), _ms(2700), _ms(3900)];
      for (final word in words) {
        addWord(samples, word, _ms(500));
      }

      final beats = detectBeats(samples, sampleRate: testSampleRate);

      expect(_worstMiss(beats, words), lessThanOrEqualTo(_ms(25)));
    });

    test('lets a hit right after a much stronger one fade into it, but fires '
        'on the same hit alone', () {
      final samples = silentAudio(const Duration(seconds: 3));
      addKick(samples, _ms(500));
      addKick(samples, _ms(900), level: 0.05);
      addKick(samples, _ms(2200), level: 0.05);

      final beats = detectBeats(samples, sampleRate: testSampleRate);

      expect(
        _worstMiss(beats, [_ms(500), _ms(2200)]),
        lessThanOrEqualTo(_ms(10)),
      );
    });

    test('fires on a sound only a moment long', () {
      final samples = silentAudio(_ms(600));
      addWord(samples, _ms(100), _ms(300));

      final beats = detectBeats(samples, sampleRate: testSampleRate);

      expect(_worstMiss(beats, [_ms(100)]), lessThanOrEqualTo(_ms(25)));
    });

    test('fires nothing in silence or a steady tone', () {
      // Already playing where the sound starts, as when it is cut into.
      final tone = silentAudio(const Duration(seconds: 3));
      for (var i = 0; i < tone.length; i++) {
        tone[i] = 0.6 * math.sin(2 * math.pi * 440 * i / testSampleRate);
      }

      expect(
        detectBeats(
          silentAudio(const Duration(seconds: 3)),
          sampleRate: testSampleRate,
        ),
        isEmpty,
      );
      expect(detectBeats(tone, sampleRate: testSampleRate), isEmpty);
    });
  });

  group('analyzeOnsets', () {
    test('finds the hits detectBeats finds, and how strongly each 5 ms frame '
        'rises, strongest at a kick', () {
      final samples = silentAudio(const Duration(seconds: 3));
      final kicks = [_ms(500), _ms(1500), _ms(2500)];
      for (final kick in kicks) {
        addKick(samples, kick);
      }

      final onsets = analyzeOnsets(samples, sampleRate: testSampleRate);

      expect(
        onsets.hits,
        equals(detectBeats(samples, sampleRate: testSampleRate)),
      );
      expect(onsets.frameSeconds, closeTo(0.005, 1e-9));
      expect(onsets.strength, hasLength(600));
      var strongest = 0;
      for (var i = 1; i < onsets.strength.length; i++) {
        if (onsets.strength[i] > onsets.strength[strongest]) strongest = i;
      }
      final at = _ms(strongest * 5);
      expect(
        kicks.any((kick) => (kick - at).abs() <= _ms(25)),
        isTrue,
        reason: 'strongest rise at $at',
      );
    });

    test('reads nothing in silence or below 800 samples a second', () {
      final drums = silentAudio(const Duration(seconds: 2));
      addKick(drums, _ms(500));

      expect(
        analyzeOnsets(
          silentAudio(const Duration(seconds: 2)),
          sampleRate: testSampleRate,
        ),
        same(OnsetAnalysis.none),
      );
      expect(
        analyzeOnsets(drums, sampleRate: 400),
        same(OnsetAnalysis.none),
      );
    });
  });

  group('estimateTempo', () {
    for (final bpm in [90, 120, 128, 150]) {
      test('reads a drum loop at $bpm beats a minute to within a '
          'millisecond, as a steady beat', () {
        final tempo = estimateTempo(_evidenceOf(_drumLoop(bpm)));

        expect(tempo, isNotNull);
        expect(tempo!.isSteady, isTrue);
        expect(tempo.beatsPerMinute, closeTo(bpm, 0.1));
        expect(
          (tempo.beat - _beatOf(bpm)).abs(),
          lessThanOrEqualTo(_ms(1)),
        );
      });
    }

    test('reads the kicks, not the hi-hats between them, as the beat', () {
      final tempo = estimateTempo(_evidenceOf(_drumLoop(90, hiHats: true)));

      expect(tempo?.beatsPerMinute, closeTo(90, 0.1));
    });

    test('reads the same beat from a loop read in two halves as from it '
        'whole', () {
      final loop = _drumLoop(128);
      final half = loop.length ~/ 2;

      final whole = estimateTempo(_evidenceOf(loop))!;
      final halves = estimateTempo(
        _evidenceOf(Float32List.sublistView(loop, 0, half)) +
            _evidenceOf(Float32List.sublistView(loop, half)),
      )!;

      expect(halves.isSteady, isTrue);
      expect((halves.beat - whole.beat).abs(), lessThanOrEqualTo(_ms(1)));
    });

    test('reads a beat from pieces together that none holds alone', () {
      final loop = _drumLoop(120, seconds: 3);
      final third = loop.length ~/ 3;
      final pieces = [
        for (var i = 0; i < 3; i++)
          _evidenceOf(
            Float32List.sublistView(loop, i * third, (i + 1) * third),
          ),
      ];

      expect(pieces.map(estimateTempo), everyElement(isNull));
      expect(
        estimateTempo(pieces[0] + pieces[1] + pieces[2])?.beatsPerMinute,
        closeTo(120, 0.5),
      );
    });

    test('adds nothing for a stretch with no frames', () {
      final loop = _evidenceOf(_drumLoop(120));
      final empty = TempoEvidence.of(Float32List(0), frameSeconds: 0.005);

      expect(estimateTempo(empty + loop), equals(estimateTempo(loop)));
      expect(estimateTempo(loop + empty), equals(estimateTempo(loop)));
    });

    test('finds no steady beat in words spoken at uneven gaps', () {
      final random = math.Random(7);
      final samples = silentAudio(const Duration(seconds: 20));
      for (
        var at = _ms(200);
        at < _ms(19000);
        at += _ms(350 + random.nextInt(700))
      ) {
        addWord(samples, at, _ms(120 + random.nextInt(200)));
      }

      final tempo = estimateTempo(_evidenceOf(samples));

      expect(tempo?.isSteady ?? false, isFalse);
    });

    test('finds no beat in silence or a single bang', () {
      final bang = silentAudio(const Duration(seconds: 6));
      addKick(bang, _ms(1000));

      expect(
        estimateTempo(
          TempoEvidence.of(Float32List(0), frameSeconds: 0.005),
        ),
        isNull,
      );
      expect(estimateTempo(_evidenceOf(bang)), isNull);
    });

    test('finds no beat in a stretch too short to hold four of them', () {
      expect(
        estimateTempo(_evidenceOf(_drumLoop(120, seconds: 1))),
        isNull,
      );
      expect(
        estimateTempo(_evidenceOf(_drumLoop(120, seconds: 3))),
        isNotNull,
      );
    });
  });
}

Duration _beatOf(int bpm) => Duration(microseconds: 60000000 ~/ bpm);

/// A drum loop of [seconds] at [bpm], a kick on every beat and, with
/// [hiHats], a hi-hat between.
Float32List _drumLoop(int bpm, {int seconds = 20, bool hiHats = false}) {
  final beat = _beatOf(bpm);
  final length = Duration(seconds: seconds);
  final samples = silentAudio(length);
  for (var at = _ms(250); at < length; at += beat) {
    addKick(samples, at);
    if (hiHats) addHiHat(samples, at + beat ~/ 2);
  }
  return samples;
}

TempoEvidence _evidenceOf(Float32List samples) {
  final onsets = analyzeOnsets(samples, sampleRate: testSampleRate);
  return TempoEvidence.of(onsets.strength, frameSeconds: onsets.frameSeconds);
}
