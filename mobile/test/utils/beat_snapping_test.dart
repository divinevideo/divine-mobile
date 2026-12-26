import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/utils/beat_snapping.dart';

Duration _ms(int milliseconds) => Duration(milliseconds: milliseconds);

void main() {
  group('nearestOnset', () {
    final onsets = [_ms(500), _ms(1000), _ms(1600)];

    test('snaps onto the hit nearest the position within reach', () {
      expect(nearestOnset(onsets, _ms(950)), equals(_ms(1000)));
      expect(nearestOnset(onsets, _ms(1080)), equals(_ms(1000)));
      expect(nearestOnset(onsets, _ms(1550)), equals(_ms(1600)));
      expect(nearestOnset(onsets, _ms(400)), equals(_ms(500)));
    });

    test('snaps onto nothing further than its reach', () {
      expect(nearestOnset(onsets, _ms(1300)), isNull);
      expect(nearestOnset(onsets, _ms(1900)), isNull);
      expect(
        nearestOnset(onsets, _ms(1100), reach: _ms(50)),
        isNull,
      );
    });

    test('snaps onto nothing in a sound with no hits', () {
      expect(nearestOnset(const [], _ms(1000)), isNull);
    });
  });

  group('snapLoopLength', () {
    const beat = Duration(milliseconds: 500);

    test('rounds a length to the nearest whole number of beats', () {
      expect(
        snapLoopLength(
          _ms(2700),
          beat: beat,
          shortest: _ms(1000),
          longest: _ms(6000),
        ),
        equals(_ms(2500)),
      );
      expect(
        snapLoopLength(
          _ms(2800),
          beat: beat,
          shortest: _ms(1000),
          longest: _ms(6000),
        ),
        equals(_ms(3000)),
      );
    });

    test('keeps whole beats between the shortest and longest length', () {
      expect(
        snapLoopLength(
          _ms(200),
          beat: beat,
          shortest: _ms(1200),
          longest: _ms(6000),
        ),
        equals(_ms(1500)),
      );
      expect(
        snapLoopLength(
          _ms(6400),
          beat: beat,
          shortest: _ms(1000),
          longest: _ms(5800),
        ),
        equals(_ms(5500)),
      );
    });

    test('keeps the length itself when not one beat fits', () {
      expect(
        snapLoopLength(
          _ms(1100),
          beat: _ms(2000),
          shortest: _ms(1000),
          longest: _ms(1500),
        ),
        equals(_ms(1100)),
      );
      expect(
        snapLoopLength(
          _ms(1900),
          beat: Duration.zero,
          shortest: _ms(1000),
          longest: _ms(1500),
        ),
        equals(_ms(1500)),
      );
    });
  });

  group('beatsIn', () {
    test('counts the beats in a whole number of them', () {
      expect(beatsIn(_ms(4000), _ms(500)), equals(8));
      expect(
        beatsIn(const Duration(microseconds: 3999500), _ms(500)),
        equals(8),
      );
    });

    test('counts nothing in a length between whole beats', () {
      expect(beatsIn(_ms(4100), _ms(500)), isNull);
      expect(beatsIn(_ms(100), _ms(500)), isNull);
      expect(beatsIn(_ms(4000), Duration.zero), isNull);
    });
  });

  group('beatGrid', () {
    const beat = Duration(milliseconds: 500);

    /// A kick every [beat] from [first], [count] of them.
    List<Duration> kicks(Duration first, int count, {Duration every = beat}) =>
        [for (var i = 0; i < count; i++) first + every * i];

    test('places the beats on the kicks, in step with them from the start '
        'of the sound', () {
      final grid = beatGrid(
        kicks(_ms(250), 20),
        beat: beat,
        length: const Duration(seconds: 10),
      );

      expect(grid, equals(kicks(_ms(250), 20)));
    });

    test('keeps to the beats past hits between them', () {
      final onsets = [
        ...kicks(_ms(250), 20),
        for (var i = 0; i < 20; i += 3) _ms(500 + 500 * i),
      ]..sort();

      final grid = beatGrid(
        onsets,
        beat: beat,
        length: const Duration(seconds: 10),
      );

      expect(grid, equals(kicks(_ms(250), 20)));
    });

    test('follows kicks that drift away from the beat it was given', () {
      final drifting = kicks(_ms(250), 40, every: _ms(504));

      final grid = beatGrid(
        drifting,
        beat: beat,
        length: drifting.last + beat ~/ 4,
      );

      expect(grid, equals(drifting));
    });

    test('keeps beating through a break and lands on the kicks after it', () {
      final onsets = [...kicks(_ms(250), 8), ...kicks(_ms(6250), 8)];

      final grid = beatGrid(
        onsets,
        beat: beat,
        length: const Duration(seconds: 10),
      );

      expect(grid, equals(kicks(_ms(250), 20)));
    });

    test('beats from the start of a sound with no hits read yet, and not at '
        'all without a beat or a length', () {
      expect(
        beatGrid(const [], beat: beat, length: _ms(1600)),
        equals([Duration.zero, _ms(500), _ms(1000), _ms(1500)]),
      );
      expect(
        beatGrid(const [], beat: Duration.zero, length: _ms(1600)),
        isEmpty,
      );
      expect(beatGrid(const [], beat: beat, length: Duration.zero), isEmpty);
    });
  });
}
