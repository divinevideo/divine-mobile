import 'package:effect_catalog_repository/effect_catalog_check.dart';
import 'package:test/test.dart';

import '../helpers/signed_catalog.dart';

void main() {
  final appEffects = AppEffects.fromJson(const {
    'names': ['glow', 'strobe', 'divine.echo', 'divine.stutter', 'divine.fog'],
    'flashing': ['strobe'],
    'readEarlierFrames': ['divine.echo', 'divine.stutter'],
  });

  List<String> problemsOf(List<Object?> effects) => effectCatalogProblems(
    catalogContent(effects: effects),
    appEffects: appEffects,
  );

  Map<String, Object?> mixOf(List<String> names, {String state = 'listed'}) =>
      mixJson(
        state: state,
        effects: [
          for (final name in names) {'effect': name, 'strength': 0.5},
        ],
      );

  group('effectCatalogProblems', () {
    test('lets a catalog of looks and mixes out', () {
      expect(
        problemsOf([
          effectJson(),
          mixOf(['glow', 'divine.echo', 'divine.remoteLook.sunset']),
        ]),
        isEmpty,
      );
    });

    test('refuses what is no catalog', () {
      expect(effectCatalogProblems('{}', appEffects: appEffects), [
        'This is no catalog.',
      ]);
    });

    test('names every entry the app would leave out', () {
      expect(
        problemsOf([
          effectJson(tableHash: 'short'),
          mixJson(effects: const <Object?>[]),
          'no entry',
          effectJson(kind: 'later'),
        ]),
        [
          'divine.remoteLook.sunset: the app cannot read it.',
          'divine.mix.newYear: the app cannot read it.',
          'Entry 3: the app cannot read it.',
          'divine.remoteLook.sunset: the app cannot read it.',
        ],
      );
    });

    test('refuses a state the app does not know, which it would read as '
        'retired', () {
      expect(
        problemsOf([
          effectJson(state: 'Blocked'),
          mixOf(['glow'], state: 'live'),
        ]),
        [
          'divine.remoteLook.sunset: the app does not know the state Blocked.',
          'divine.mix.newYear: the app does not know the state live.',
        ],
      );
    });

    test('refuses an id that is there twice, also when one of them is a '
        'block', () {
      const id = 'divine.remoteLook.sunset';
      for (final second in [
        effectJson(version: 2),
        {'id': id, 'state': 'blocked'},
      ]) {
        expect(problemsOf([effectJson(), second]), [
          '$id: it is in the catalog twice.',
        ]);
      }
    });

    test('refuses an empty name in any language', () {
      expect(
        problemsOf([
          mixJson(
            name: {'en': 'New Year', 'de': ' '},
            effects: [
              {'effect': 'glow', 'strength': 0.5},
            ],
          ),
        ]),
        ['divine.mix.newYear: its name is empty (de).'],
      );
    });

    test('refuses a mix with an effect that flashes', () {
      expect(
        problemsOf([
          mixOf(['glow', 'strobe']),
        ]),
        ['divine.mix.newYear: strobe flashes.'],
      );
    });

    test('refuses a mix with an effect the app does not have', () {
      const gone = 'divine.remoteLook.gone';
      expect(
        problemsOf([
          mixOf(['glow', 'divine.later', gone]),
        ]),
        [
          'divine.mix.newYear: the app has no effect divine.later for a mix.',
          'divine.mix.newYear: the app has no effect $gone for a mix.',
        ],
      );
    });

    test('refuses a mix with a retired look', () {
      const look = 'divine.remoteLook.sunset';
      expect(
        problemsOf([
          effectJson(state: 'retired'),
          mixOf(['glow', look]),
        ]),
        ['divine.mix.newYear: $look is retired, so the app hides the mix.'],
      );
    });

    test('lets a block out although a mix names the look', () {
      expect(
        problemsOf([
          effectJson(state: 'blocked'),
          mixOf(['glow', 'divine.remoteLook.sunset']),
        ]),
        isEmpty,
      );
    });

    test('lets a block of only an id and a state out', () {
      const look = 'divine.remoteLook.sunset';
      expect(
        problemsOf([
          {'id': look, 'state': 'blocked'},
          mixOf(['glow', look]),
        ]),
        isEmpty,
      );
    });

    test('refuses a mix that flashes even when its look is blocked', () {
      expect(
        problemsOf([
          effectJson(state: 'blocked'),
          mixOf(['strobe', 'divine.remoteLook.sunset']),
        ]),
        ['divine.mix.newYear: strobe flashes.'],
      );
    });

    test('refuses a mix that names an effect twice', () {
      expect(
        problemsOf([
          mixOf(['glow', 'glow']),
        ]),
        ['divine.mix.newYear: it names an effect twice.'],
      );
    });

    test('refuses a mix with two effects that read earlier frames', () {
      const both = 'divine.echo, divine.stutter';
      expect(
        problemsOf([
          mixOf(['divine.echo', 'divine.fog', 'divine.stutter']),
        ]),
        ['divine.mix.newYear: only one of $both can play at a time.'],
      );
    });

    test('does not check a mix nobody is offered', () {
      expect(
        problemsOf([
          mixOf(['strobe', 'divine.later'], state: 'retired'),
        ]),
        isEmpty,
      );
    });
  });

  group('effectCatalogWarnings', () {
    List<String> warningsOf(List<Object?> effects) =>
        effectCatalogWarnings(catalogContent(effects: effects));

    test('names a mix the app hides because its look is blocked', () {
      const look = 'divine.remoteLook.sunset';
      for (final block in [
        effectJson(state: 'blocked'),
        {'id': look, 'state': 'blocked'},
      ]) {
        expect(
          warningsOf([
            block,
            mixOf(['glow', look]),
          ]),
          ['divine.mix.newYear: $look is blocked, so the app hides the mix.'],
        );
      }
    });

    test('says nothing about a mix the app shows or nobody is offered', () {
      expect(
        warningsOf([
          effectJson(),
          mixOf(['glow', 'divine.remoteLook.sunset']),
        ]),
        isEmpty,
      );
      expect(
        warningsOf([
          effectJson(state: 'blocked'),
          mixOf(['divine.remoteLook.sunset'], state: 'retired'),
        ]),
        isEmpty,
      );
    });

    test('leaves what is no catalog to the problems', () {
      expect(effectCatalogWarnings('{}'), isEmpty);
    });
  });
}
