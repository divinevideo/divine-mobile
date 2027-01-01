// ABOUTME: Checks what effects.json may hold and that every problem in it is
// ABOUTME: named, so a look the app would skip is never published.

import 'dart:convert';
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

    EffectsFile readFile() => readEffects(folder, languages: {'en', 'de'});
    List<EffectSource> read() => readFile().effects;

    Matcher failsWith(String problem) => throwsA(
      isA<CatalogProblems>().having(
        (error) => error.problems,
        'problems',
        [contains(problem)],
      ),
    );

    /// Like [failsWith], when the change breaks something else as well.
    Matcher throwsProblemWith(String problem) => throwsA(
      isA<CatalogProblems>().having(
        (error) => error.problems,
        'problems',
        contains(contains(problem)),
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
          ('a kind it cannot publish', {'kind': 'shader2'}, '"kind"'),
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

    test('reads a shader effect with its two texts from its folder', () {
      writeShader(
        folder,
        'honeycomb',
        glsl: 'glsl',
        metal: 'metal',
        changes: {
          'version': 2,
          'name': {'en': 'Honeycomb', 'de': 'Wabe'},
        },
      );
      writeEffects(folder, [shaderEntry('honeycomb', state: 'retired')]);

      final shader = read().single as ShaderSource;

      expect(shader.id, equals('divine.remoteShader.honeycomb'));
      expect(shader.state, equals(CatalogEntryState.retired));
      expect(shader.names, equals({'en': 'Honeycomb', 'de': 'Wabe'}));
      expect(shader.spec.version, equals(2));
      expect(
        shader.texts.map((file, bytes) => MapEntry(file, utf8.decode(bytes))),
        equals({CatalogFile.glsl: 'glsl', CatalogFile.metal: 'metal'}),
      );
    });

    for (final (name, change, problem)
        in <(String, Map<String, Object?>, String)>[
          ('the id of a look', {'id': 'divine.remoteLook.honeycomb'}, '"id"'),
          (
            'an id its folder does not have',
            {'id': 'divine.remoteShader.waves'},
            'has the id divine.remoteShader.honeycomb',
          ),
          (
            'a name that belongs in its folder',
            {
              'name': {'en': 'Honeycomb'},
            },
            '"name"',
          ),
          (
            'a folder outside the folder',
            {'folder': '../honeycomb'},
            '"folder"',
          ),
          (
            'a folder that is not there',
            {'folder': 'waves'},
            'effect.json is missing',
          ),
          ('an unknown state', {'state': 'hidden'}, '"state"'),
        ]) {
      test('refuses a shader effect with $name', () {
        writeShader(folder, 'honeycomb');
        writeEffects(folder, [
          {...shaderEntry('honeycomb'), ...change},
        ]);

        expect(read, throwsProblemWith(problem));
      });
    }

    for (final (name, change, problem)
        in <(String, Map<String, Object?>, String)>[
          (
            'no English name',
            {
              'name': {'de': 'Wabe'},
            },
            'English',
          ),
          (
            'an empty English name',
            {
              'name': {'en': ''},
            },
            'English',
          ),
          (
            'a language the app does not have',
            {
              'name': {'en': 'Honeycomb', 'xx': 'Honeycomb'},
            },
            '"xx"',
          ),
          ('a category the app does not have', {'category': 'new'}, 'category'),
        ]) {
      test('refuses a shader effect whose folder has $name', () {
        writeShader(folder, 'honeycomb', changes: change);
        writeEffects(folder, [shaderEntry('honeycomb')]);

        expect(read, failsWith(problem));
      });
    }

    test('reads where shader effects are switched off', () {
      writeEffects(folder, [lookEntry('sunset')]);
      expect(readFile().shadersOffOn, isEmpty);

      writeEffects(
        folder,
        [lookEntry('sunset')],
        fields: {
          'shadersOffOn': ['ios'],
        },
      );
      expect(readFile().shadersOffOn, equals(['ios']));

      writeEffects(
        folder,
        [lookEntry('sunset')],
        fields: {'shadersOffOn': 'ios'},
      );
      expect(read, failsWith('shadersOffOn: needs a list'));
    });

    // A misspelled switch would leave shader effects on without a word.
    test('refuses a field beside the list that it does not know', () {
      writeEffects(
        folder,
        [lookEntry('sunset')],
        fields: {
          'shaderOffOn': ['ios'],
        },
      );

      expect(read, failsWith('"shaderOffOn"'));
    });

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
