// ABOUTME: Tests the check an effect catalog goes through before publishing, and
// ABOUTME: keeps its list of the app's effects equal to the ones in the code.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/ready_made_effect_style.dart';
import 'package:openvine/models/video_editor/remote_effect_mix.dart';

import '../../tools/check_effect_catalog.dart';

void main() {
  final appEffects = File('tools/catalog_effects.json');

  group('catalog_effects.json', () {
    test('lists every effect a mix can have by the name a catalog uses', () {
      List<String> namesOf(bool Function(EditorEffectType type) test) => [
        for (final type in EditorEffectType.values)
          if (test(type)) catalogEffectName(type),
      ];

      expect(
        jsonDecode(appEffects.readAsStringSync()),
        equals({
          'names': unorderedEquals(namesOf(fitsInMix)),
          'flashing': unorderedEquals(namesOf((type) => type.isFlashing)),
          'readEarlierFrames': unorderedEquals(
            namesOf((type) => type.readsEarlierFrames),
          ),
        }),
        reason:
            'Add a new effect to tools/catalog_effects.json. Never rename or '
            'remove one that is there: published mixes name it.',
      );
    });
  });

  group('checkEffectCatalogFile', () {
    late Directory folder;

    setUp(() => folder = Directory.systemTemp.createTempSync('effect_catalog'));
    tearDown(() => folder.deleteSync(recursive: true));

    List<String> problemsOf(List<Object?> entries) => checkEffectCatalogFile(
      File('${folder.path}/content.json')
        ..writeAsStringSync(jsonEncode({'revision': 1, 'effects': entries})),
      appEffects: appEffects,
    );

    Map<String, Object?> mix(String id, List<(String, double)> effects) => {
      'id': 'divine.mix.$id',
      'kind': 'mix1',
      'state': 'listed',
      'name': {'en': id},
      'effects': [
        for (final (name, strength) in effects)
          {'effect': name, 'strength': strength},
      ],
    };

    test('lets every mix of the app out', () {
      expect(
        problemsOf([
          for (final style in ReadyMadeEffectStyle.values)
            mix(style.name, [
              for (final effect in style.style.effects)
                (catalogEffectName(effect.type), effect.intensity),
            ]),
        ]),
        isEmpty,
      );
    });

    test('holds back a mix with a flashing or an unknown effect', () {
      expect(
        problemsOf([
          mix('storm', [('divine.rain', 0.6), ('divine.lightning', 0.8)]),
          mix('typo', [('divine.rian', 0.6)]),
        ]),
        [
          'divine.mix.storm: divine.lightning flashes.',
          'divine.mix.typo: the app has no effect divine.rian for a mix.',
        ],
      );
    });
  });
}
