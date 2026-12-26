// ABOUTME: Tests how Komiku's and Loyalty Freak Music's album zips become import
// ABOUTME: candidates: track titles, the tracks left out and the credit.

import 'package:flutter_test/flutter_test.dart';

import '../../../tools/sound_import/loyalty_freak_music.dart';
import '../../../tools/sound_import/sound_candidate.dart';
import '../../../tools/sound_import/zip_archive.dart';

ZipEntry _entry(String name, {int size = 100}) => ZipEntry(
  name: name,
  method: 0,
  compressedSize: size,
  size: size,
  localHeaderOffset: 0,
);

LoyaltyFreakRelease _release(String slug) =>
    loyaltyFreakReleases.firstWhere((release) => release.slug == slug);

void main() {
  group('loyaltyFreakTrackTitle', () {
    test('reads the title after the track number', () {
      expect(
        loyaltyFreakTrackTitle(
          'Loyalty Freak Music - ROBOT DANCE! - 02 High Technologic Beat '
          'Explosion.mp3',
        ),
        equals('High Technologic Beat Explosion'),
      );
    });

    test('restores the accents the first Komiku album dropped', () {
      expect(
        loyaltyFreakTrackTitle('Komiku_-_08_-_Un_dsert.mp3'),
        equals('Un désert'),
      );
      expect(
        loyaltyFreakTrackTitle('Komiku_-_05_-_La_Citadelle.mp3'),
        equals('La Citadelle'),
      );
    });

    test('turns the trailing dash back into a question mark', () {
      expect(
        loyaltyFreakTrackTitle(
          'Loyalty Freak Music - GAME MUSIC - 08 Is this a waltz on piano '
          '-.mp3',
        ),
        equals('Is this a waltz on piano ?'),
      );
    });

    test('drops the words that stood for emoji', () {
      expect(
        loyaltyFreakTrackTitle(
          'Loyalty Freak Music - BLEEPS AND BLOOPS - 04 Making my bleep ready '
          'for action -eyes- -muscle-.mp3',
        ),
        equals('Making my bleep ready for action'),
      );
    });

    test('ignores the cover and licence files', () {
      expect(loyaltyFreakTrackTitle('cover.jpg'), isNull);
      expect(loyaltyFreakTrackTitle('Licence CC0.txt'), isNull);
    });
  });

  group('loyaltyFreakCandidates', () {
    test('credits the album artist under CC0, read from the zip', () {
      final release = _release('robot-dance');
      const name =
          'Loyalty Freak Music - ROBOT DANCE! - 01 Everyone is so alive.mp3';

      final candidate = loyaltyFreakCandidates(release, [
        _entry(name, size: 9000000),
      ]).single;

      expect(candidate.title, equals('Everyone is so alive'));
      expect(candidate.creatorName, equals('Loyalty Freak Music'));
      expect(candidate.license, same(SoundLicense.cc0));
      expect(candidate.kind, equals(SoundKind.music));
      expect(candidate.downloadUrl, equals(release.zipUrl));
      expect(candidate.archiveEntry, equals(name));
      expect(
        candidate.sourcePage,
        equals('https://loyaltyfreakmusic.com/music/robot-dance/'),
      );
      expect(candidate.tags, isNot(contains('utilitarianmusic')));
    });

    test('leaves out the tracks made for commercials', () {
      final candidates = loyaltyFreakCandidates(_release('lofi-ftw'), [
        _entry(
          'Loyalty Freak Music - LOFI FTW - 01 Lack of Color - That '
          'tenderness.mp3',
        ),
        _entry('Loyalty Freak Music - LOFI FTW - 04 Take this seriously.mp3'),
      ]);

      expect(
        candidates.map((candidate) => candidate.title),
        equals(['Take this seriously']),
      );
    });

    test('leaves out the remixes of a CC BY-SA track', () {
      final candidates = loyaltyFreakCandidates(_release('game-music'), [
        _entry('Loyalty Freak Music - GAME MUSIC - 01 Ghost Village.mp3'),
        _entry('Loyalty Freak Music - GAME MUSIC - 02 Ghost Mansion.mp3'),
        _entry('Loyalty Freak Music - GAME MUSIC - 03 Ghost Gardening.mp3'),
      ]);

      expect(
        candidates.map((candidate) => candidate.title),
        equals(['Ghost Village']),
      );
    });
  });

  group('loyaltyFreakReleases', () {
    test('leaves out the albums built on old samples', () {
      expect(
        loyaltyFreakReleases.map((release) => release.slug),
        isNot(contains(startsWith('fuzzy-trip'))),
      );
    });
  });
}
