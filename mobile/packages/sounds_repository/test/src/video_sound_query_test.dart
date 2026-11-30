import 'package:sounds_repository/sounds_repository.dart';
import 'package:test/test.dart';

({String label, double confidence}) seen(String label, double confidence) =>
    (label: label, confidence: confidence);

void main() {
  group('videoSoundQueryFor', () {
    test('reads a dog as playful music and searches its name', () {
      expect(
        videoSoundQueryFor([
          seen('dog', 0.92),
          seen('canine', 0.92),
          seen('animal', 0.95),
        ]),
        const VideoSoundQuery(
          moods: ['bouncy', 'humorous', 'uplifting'],
          subject: 'dog',
        ),
      );
    });

    test("reads Android's spellings like Apple's", () {
      expect(
        videoSoundQueryFor([seen('Pixie-bob', 0.7), seen('Cat', 0.8)]),
        const VideoSoundQuery(
          moods: ['bouncy', 'humorous', 'bright'],
          subject: 'cat',
        ),
      );
    });

    test('counts a label once, with its best frame', () {
      // Three frames of a beach outweigh one frame of a skateboard only if
      // they were summed; at their best, the skateboard is surer.
      expect(
        videoSoundQueryFor([
          seen('beach', 0.6),
          seen('beach', 0.6),
          seen('beach', 0.6),
          seen('skateboard', 0.9),
        ])?.moods.first,
        'driving',
      );
    });

    test('adds the first new mood of a strong second scene', () {
      expect(
        videoSoundQueryFor([seen('dog', 0.9), seen('beach', 0.8)]),
        const VideoSoundQuery(
          moods: ['bouncy', 'humorous', 'bright'],
          subject: 'dog',
        ),
      );
    });

    test('leaves out a second scene much weaker than the first', () {
      expect(
        videoSoundQueryFor([
          seen('dog', 0.9),
          seen('canine', 0.9),
          seen('beach', 0.6),
        ])?.moods,
        ['bouncy', 'humorous', 'uplifting'],
      );
    });

    test('takes the subject of the second scene when the first has none', () {
      expect(
        videoSoundQueryFor([seen('beach', 0.9), seen('birthday_cake', 0.7)]),
        const VideoSoundQuery(
          moods: ['bright', 'relaxed', 'bouncy'],
          subject: 'birthday',
        ),
      );
    });

    test('gives a tie to the scene listed first', () {
      expect(
        videoSoundQueryFor([seen('cat', 0.8), seen('dog', 0.8)])?.subject,
        'dog',
      );
    });

    test('suggests nothing for what it cannot place', () {
      expect(videoSoundQueryFor(const []), isNull);
      expect(
        videoSoundQueryFor([seen('structure', 0.99), seen('people', 0.9)]),
        isNull,
      );
    });

    test('suggests nothing for a scene it is unsure of', () {
      expect(videoSoundQueryFor([seen('dog', 0.4)]), isNull);
    });
  });

  group(VideoSoundQuery, () {
    test('is equal to a query with the same moods and subject', () {
      const query = VideoSoundQuery(moods: ['calming'], subject: 'cat');

      expect(
        query,
        equals(const VideoSoundQuery(moods: ['calming'], subject: 'cat')),
      );
      expect(
        query.hashCode,
        const VideoSoundQuery(moods: ['calming'], subject: 'cat').hashCode,
      );
      expect(query, isNot(const VideoSoundQuery(moods: ['calming'])));
      expect(query, isNot(const VideoSoundQuery(moods: ['epic'])));
      expect(
        query,
        isNot(
          const VideoSoundQuery(moods: ['calming', 'epic'], subject: 'cat'),
        ),
      );
    });
  });
}
