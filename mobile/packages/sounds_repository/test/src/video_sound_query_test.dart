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
        videoSoundQueryFor([
          seen('structure', 0.99),
          seen('wood_processed', 0.9),
        ]),
        isNull,
      );
    });

    test('reads people as upbeat music when nothing else fits', () {
      expect(
        videoSoundQueryFor([seen('people', 0.9), seen('adult', 0.85)]),
        const VideoSoundQuery(moods: ['bright', 'grooving', 'bouncy']),
      );
    });

    test('lets any other scene win over people, however sure', () {
      expect(
        videoSoundQueryFor([
          seen('people', 0.95),
          seen('adult', 0.9),
          seen('eyeglasses', 0.8),
          seen('beach', 0.6),
        ])?.moods,
        ['bright', 'relaxed', 'grooving'],
      );
    });

    test('adds a mood of a second everyday scene', () {
      expect(
        videoSoundQueryFor([
          seen('people', 0.9),
          seen('interior_room', 0.8),
        ])?.moods,
        ['bright', 'grooving', 'relaxed'],
      );
    });

    test('reads a horse as uplifting music and searches its name', () {
      expect(
        videoSoundQueryFor([seen('horse', 0.9), seen('equestrian', 0.7)]),
        const VideoSoundQuery(
          moods: ['driving', 'bouncy', 'grooving'],
          subject: 'horse',
        ),
      );
    });

    test('reads an animal it cannot name like other animals', () {
      expect(
        videoSoundQueryFor([seen('animal', 0.9), seen('mammal', 0.85)])?.moods,
        ['bouncy', 'bright', 'uplifting'],
      );
    });

    test('reads open sky as calm music when nothing else fits', () {
      expect(
        videoSoundQueryFor([seen('sky', 0.8), seen('outdoor', 0.7)])?.moods,
        ['calming', 'relaxed', 'uplifting'],
      );
    });

    test('reads people calmer in a dark video', () {
      expect(
        videoSoundQueryFor(
          [seen('people', 0.9), seen('adult', 0.85)],
          look: VideoLook.dark,
        )?.moods,
        ['grooving', 'relaxed', 'bass'],
      );
    });

    test('reads people livelier in a colourful video', () {
      expect(
        videoSoundQueryFor(
          [seen('people', 0.9), seen('adult', 0.85)],
          look: VideoLook.vivid,
        )?.moods,
        ['bouncy', 'bright', 'uplifting'],
      );
    });

    test("takes the second scene's mood for the look too", () {
      expect(
        videoSoundQueryFor(
          [seen('people', 0.9), seen('interior_room', 0.8)],
          look: VideoLook.dark,
        )?.moods,
        ['grooving', 'relaxed', 'calming'],
      );
    });

    test('keeps the moods of a scene that has none for the look', () {
      expect(
        videoSoundQueryFor([
          seen('dog', 0.92),
          seen('canine', 0.92),
        ], look: VideoLook.dark),
        const VideoSoundQuery(
          moods: ['bouncy', 'humorous', 'uplifting'],
          subject: 'dog',
        ),
      );
    });

    test('reads a bedroom as a room, not as a vehicle', () {
      // What Vision saw in a bedroom on an iPhone, its vague `conveyance`
      // as sure as the pillows.
      expect(
        videoSoundQueryFor([
          seen('structure', 0.87),
          seen('bedding', 0.77),
          seen('pillow', 0.75),
          seen('conveyance', 0.74),
          seen('bed', 0.68),
          seen('interior_room', 0.61),
        ])?.moods,
        ['relaxed', 'grooving', 'calming'],
      );
    });

    test('reads a toy figure as playful music', () {
      // What Vision saw in a figurine on a wooden table.
      expect(
        videoSoundQueryFor([
          seen('art', 0.66),
          seen('statue', 0.66),
          seen('toy', 0.46),
          seen('figurine', 0.46),
        ])?.moods,
        ['humorous', 'bouncy', 'bright'],
      );
    });

    test('suggests nothing for a scene it is unsure of', () {
      expect(videoSoundQueryFor([seen('dog', 0.4)]), isNull);
    });
  });

  group(VideoLook, () {
    test('reads a dim video as dark', () {
      expect(VideoLook.of(luma: 0.29, chroma: 0.5), VideoLook.dark);
    });

    test('reads a bright, colourful video as vivid', () {
      expect(VideoLook.of(luma: 0.4, chroma: 0.18), VideoLook.vivid);
    });

    test('reads a bright grey or a dim colourful video as plain', () {
      expect(VideoLook.of(luma: 0.6, chroma: 0.17), VideoLook.plain);
      expect(VideoLook.of(luma: 0.39, chroma: 0.4), VideoLook.plain);
      expect(VideoLook.of(luma: 0.3, chroma: 0.1), VideoLook.plain);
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
