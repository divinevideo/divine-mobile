// ABOUTME: Tests for the effect mixes of the catalog: how one goes on a video,
// ABOUTME: and when this build does not offer it.

import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/ready_made_effect_style.dart';
import 'package:openvine/models/video_editor/remote_effect_mix.dart';
import 'package:openvine/models/video_editor/remote_look.dart';

import '../../helpers/fake_effect_catalog.dart';

void main() {
  EffectStyle? styleOf(
    List<(String, double)> effects, {
    List<CatalogLook> looks = const [],
    Set<String> otherBlockedIds = const {},
  }) {
    final mix = catalogMix(effects: effects);
    return effectStyleOfMix(
      mix,
      EffectCatalog(
        revision: 1,
        looks: looks,
        mixes: [mix],
        otherBlockedIds: otherBlockedIds,
      ),
    );
  }

  group('effectStyleOfMix', () {
    test('makes the same effects of a published mix as of the one in the '
        'app', () {
      for (final style in ReadyMadeEffectStyle.values) {
        final published = styleOf([
          for (final effect in style.style.effects)
            (catalogEffectName(effect.type), effect.intensity),
        ])!;
        List<EditorVideoEffect> placed(EffectStyle style) {
          var next = 0;
          return style.placedOn(
            videoEnd: const Duration(seconds: 20),
            createId: () => 'placed_${next++}',
          );
        }

        expect(
          placed(published),
          equals(placed(style.style)),
          reason: style.name,
        );
      }
    });

    test('gives a countdown the time it counts for', () {
      final countdown = styleOf([
        (introCountdownVideoEffectId, 0.5),
      ])!.effects.single;

      expect(countdown.endTime, countdownEffectDuration);
    });

    test('shows the version of a look the catalog has, also after it was '
        'stored', () {
      final look = catalogLook(version: 3);
      final style = styleOf(
        [
          ('divine.fog', 0.6),
          (look.id, 0.8),
        ],
        looks: [look],
      )!;

      expect(style.effects.last.type, EditorEffectType.custom(look.id));
      expect(style.effects.last.intensity, 0.8);
      expect(style.effects.last.remoteLook, RemoteLook.of(look));
      expect(EffectStyle.fromJson(style.toJson()), equals(style));
    });

    test('offers no mix with an effect this build does not have', () {
      expect(styleOf([('divine.fog', 0.6), ('divine.later', 0.5)]), isNull);
    });

    test('offers no mix with the emoji rain, which needs a picture', () {
      expect(styleOf([('divine.fog', 0.6), ('divine.emojiRain', 0.5)]), isNull);
    });

    test('offers no mix with a look the catalog blocks by its id alone', () {
      expect(
        styleOf(
          [('divine.fog', 0.6), (catalogLook().id, 0.8)],
          looks: [catalogLook()],
          otherBlockedIds: {catalogLook().id},
        ),
        isNull,
      );
    });

    test('offers no mix with a look the catalog withdrew or never had', () {
      const names = [('divine.fog', 0.6), ('divine.remoteLook.sunset', 0.8)];

      expect(styleOf(names, looks: [catalogLook()]), isNotNull);
      for (final state in [
        CatalogEntryState.retired,
        CatalogEntryState.blocked,
      ]) {
        expect(
          styleOf(names, looks: [catalogLook(state: state)]),
          isNull,
          reason: state.name,
        );
      }
      expect(styleOf(names), isNull);
    });
  });
}
