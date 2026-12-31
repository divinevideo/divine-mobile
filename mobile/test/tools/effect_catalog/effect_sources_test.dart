// ABOUTME: Checks what effects.json may hold and that every problem in it is
// ABOUTME: named, so a look the app would skip is never published.

import 'dart:io';

import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../tools/effect_catalog/effect_sources.dart';
import '../../../tools/generate_looks.dart';
import 'effect_fixtures.dart';

void main() {
  group('readEffects', () {
    late Directory folder;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('look-sources-test-');
      writeCube(folder, 'sunset', swapped);
    });
    tearDown(() => folder.deleteSync(recursive: true));

    List<EffectSource> read() => readEffects(folder, languages: {'en', 'de'});

    Matcher failsWith(String problem) => throwsA(
      isA<CatalogProblems>().having(
        (error) => error.problems,
        'problems',
        [contains(problem)],
      ),
    );

    test('reads a look with its names and colors', () {
      writeEffects(folder, [
        lookEntry(
          'sunset',
          version: 3,
          state: 'retired',
          names: {'en': 'Sunset', 'de': 'Sonnenuntergang'},
        ),
      ]);

      final look = read().single as LookSource;

      expect(look.id, equals('divine.remoteLook.sunset'));
      expect(look.version, equals(3));
      expect(look.state, equals(CatalogEntryState.retired));
      expect(look.names, equals({'en': 'Sunset', 'de': 'Sonnenuntergang'}));
      expect(look.pixels, equals(tableOf(swapped)));
    });

    test('keeps the order, which is the order in the picker', () {
      writeCube(folder, 'dawn', inverted);
      writeEffects(folder, [lookEntry('sunset'), lookEntry('dawn')]);

      expect(
        read().map((look) => look.id),
        equals(['divine.remoteLook.sunset', 'divine.remoteLook.dawn']),
      );
    });

    for (final (name, change, problem)
        in <
          (
            String,
            Map<String, Object?>,
            String,
          )
        >[
          ('an id without the prefix', {'id': 'sunset'}, '"id"'),
          ('an id with a space', {'id': 'divine.remoteLook.sun set'}, '"id"'),
          ('a kind it cannot publish', {'kind': 'shader1'}, '"kind"'),
          ('version 0', {'version': 0}, '"version"'),
          ('an unknown state', {'state': 'hidden'}, '"state"'),
          (
            'no English name',
            {
              'name': {'de': 'Abend'},
            },
            '"en"',
          ),
          (
            'an empty name',
            {
              'name': {'en': ' '},
            },
            'empty name',
          ),
          (
            'a language the app does not have',
            {
              'name': {'en': 'Sunset', 'xx': 'Sunset'},
            },
            '"xx"',
          ),
          ('a misspelled field', {'verison': 2}, '"verison"'),
          ('a table outside the folder', {'cube': '../sunset.cube'}, '"cube"'),
          (
            'a table that is not there',
            {'cube': 'dusk.cube'},
            'does not exist',
          ),
        ]) {
      test('refuses $name', () {
        writeEffects(folder, [
          {...lookEntry('sunset'), ...change},
        ]);

        expect(read, failsWith(problem));
      });
    }

    test('reads a mix with its effects as they stand', () {
      writeEffects(folder, [
        mixEntry('newYear', {'divine.fireworks': 0.8, 'glow': 1}),
      ]);

      final mix = read().single as MixSource;

      expect(mix.id, equals('divine.mix.newYear'));
      expect(mix.names, equals({'en': 'newYear'}));
      expect(
        mix.effects,
        equals([
          {'effect': 'divine.fireworks', 'strength': 0.8},
          {'effect': 'glow', 'strength': 1},
        ]),
      );
    });

    for (final (name, change, problem)
        in <(String, Map<String, Object?>, String)>[
          ('the id of a look', {'id': 'divine.remoteLook.sunset'}, '"id"'),
          ('a color table', {'cube': 'sunset.cube'}, '"cube"'),
          ('no effect', {'effects': <Object?>[]}, 'with an effect'),
          (
            'a strength above 1',
            {
              'effects': [
                {'effect': 'glow', 'strength': 80},
              ],
            },
            'effect 1 needs',
          ),
          // The app would leave the color out and draw the mix wrong.
          (
            'a setting the app does not read',
            {
              'effects': [
                {'effect': 'glow', 'strength': 1, 'color': '#FF0000'},
              ],
            },
            'nothing else',
          ),
        ]) {
      test('refuses a mix with $name', () {
        writeEffects(folder, [
          {
            ...mixEntry('newYear', {'glow': 1}),
            ...change,
          },
        ]);

        expect(read, failsWith(problem));
      });
    }

    test('refuses a table that is not one', () {
      File('${folder.path}/sunset.cube').writeAsStringSync('LUT_3D_SIZE 17');
      writeEffects(folder, [lookEntry('sunset')]);

      expect(read, failsWith('sunset.cube: Expected a 33-point'));
    });

    test('refuses an id that is there twice', () {
      writeEffects(folder, [lookEntry('sunset'), lookEntry('sunset')]);

      expect(read, failsWith('listed twice'));
    });

    test('names the problems of every entry at once', () {
      writeEffects(folder, [
        {...lookEntry('sunset'), 'version': 0},
        'dawn',
      ]);

      expect(
        read,
        throwsA(
          isA<CatalogProblems>().having((error) => error.problems, 'problems', [
            startsWith('divine.remoteLook.sunset: '),
            startsWith('Entry 2: '),
          ]),
        ),
      );
    });

    test('refuses an empty list', () {
      writeEffects(folder, []);

      expect(read, failsWith('"effects"'));
    });

    test('refuses text that is not JSON', () {
      File('${folder.path}/effects.json').writeAsStringSync('{');

      expect(read, failsWith('is not JSON'));
    });
  });

  group('appLanguages', () {
    test('finds the languages of the app', () {
      final languages = appLanguages(Directory('lib/l10n'));

      expect(languages, containsAll(['en', 'de', 'fil']));
      expect(languages, isNot(contains('localizations')));
    });
  });
}
