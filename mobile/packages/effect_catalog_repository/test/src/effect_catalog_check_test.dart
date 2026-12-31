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

    test('refuses a mix with an effect that flashes', () {
      expect(
        problemsOf([
          mixOf(['glow', 'strobe']),
        ]),
        ['divine.mix.newYear: strobe flashes.'],
      );
    });

    test('refuses a mix with an effect the app does not have', () {
      expect(
        problemsOf([
          mixOf(['glow', 'divine.later', 'divine.remoteLook.gone']),
        ]),
        [
          'divine.mix.newYear: the app has no effect divine.later.',
          'divine.mix.newYear: the app has no effect divine.remoteLook.gone.',
        ],
      );
    });

    test('refuses a mix with a look that is not offered', () {
      const look = 'divine.remoteLook.sunset';
      for (final state in ['retired', 'blocked']) {
        expect(
          problemsOf([
            effectJson(state: state),
            mixOf(['glow', look]),
          ]),
          ['divine.mix.newYear: $look is $state, so the app hides the mix.'],
        );
      }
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
}
