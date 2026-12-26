// ABOUTME: Tests how HoliznaCC0's collection zips on OpenGameArt become import
// ABOUTME: candidates: MP3s only, the titles left out, and the credit.

import 'package:flutter_test/flutter_test.dart';

import '../../../tools/sound_import/holizna.dart';
import '../../../tools/sound_import/sound_candidate.dart';
import '../../../tools/sound_import/zip_archive.dart';

ZipEntry _entry(String name) => ZipEntry(
  name: name,
  method: 0,
  compressedSize: 100,
  size: 100,
  localHeaderOffset: 0,
);

final HoliznaCollection _scifi = holiznaCollections.firstWhere(
  (collection) => collection.slug == 'scifi-collection',
);

void main() {
  group('holiznaTrackTitle', () {
    test('reads the title after the artist name', () {
      expect(
        holiznaTrackTitle('Action Chiptune/09 HoliznaCC0 - Red Skies.mp3'),
        equals('Red Skies'),
      );
    });

    test('drops a doubled extension', () {
      expect(
        holiznaTrackTitle('Lofi/01 HoliznaCC0 - First Snow.mp3.mp3'),
        equals('First Snow'),
      );
    });
  });

  group('holiznaCandidates', () {
    test('reads the MP3 of each track, not its OGG copy', () {
      final candidates = holiznaCandidates(_scifi, 'scifi.zip', [
        _entry('SciFi/01 HoliznaCC0 - Sky Fish.mp3'),
        _entry('SciFi/01 HoliznaCC0 - Sky Fish.ogg'),
      ]);

      final candidate = candidates.single;
      expect(candidate.title, equals('Sky Fish'));
      expect(
        candidate.downloadUrl,
        equals('https://opengameart.org/sites/default/files/scifi.zip'),
      );
      expect(
        candidate.archiveEntry,
        equals('SciFi/01 HoliznaCC0 - Sky Fish.mp3'),
      );
      expect(candidate.creatorName, equals('HoliznaCC0'));
      expect(candidate.license, same(SoundLicense.cc0));
      expect(
        candidate.sourcePage,
        equals('https://opengameart.org/content/scifi-collection'),
      );
    });

    test('leaves out titles shared with albums built on samples', () {
      final candidates = holiznaCandidates(_scifi, 'scifi.zip', [
        _entry('Lofi/03 HoliznaCC0 - Waves.mp3'),
        _entry('Lofi/04 HoliznaCC0 - Pretty Little Lies.mp3'),
      ]);

      expect(candidates, isEmpty);
    });
  });
}
