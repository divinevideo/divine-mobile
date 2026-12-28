// ABOUTME: Tests for the effect styles the app brings along: what they are
// ABOUTME: made of and how they go on a video.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/ready_made_effect_style.dart';

void main() {
  group(ReadyMadeEffectStyle, () {
    List<EditorVideoEffect> placed(
      ReadyMadeEffectStyle style,
      Duration videoEnd,
    ) {
      var next = 0;
      return style.style.placedOn(
        videoEnd: videoEnd,
        createId: () => 'placed_${next++}',
      );
    }

    for (final style in ReadyMadeEffectStyle.values) {
      group(style.name, () {
        final effects = style.style.effects;

        test('mixes effects of different kinds, none of which flashes', () {
          expect(effects, hasLength(greaterThan(1)));
          expect({
            for (final effect in effects) effect.type,
          }, hasLength(effects.length));
          expect(effects.where((effect) => effect.type.isFlashing), isEmpty);
        });

        test('keeps every effect on a short and on a long video', () {
          for (final seconds in const [1, 6, 60]) {
            final onVideo = placed(style, Duration(seconds: seconds));

            expect(
              [for (final effect in onVideo) effect.type],
              [for (final effect in effects) effect.type],
              reason: '$seconds s',
            );
          }
        });

        test('reads back from storage as it was', () {
          final read = EffectStyle.fromJson(style.style.toJson());

          expect(read, equals(style.style));
        });
      });
    }

    test('looks different from every other one', () {
      final mixes = {
        for (final style in ReadyMadeEffectStyle.values)
          {for (final effect in style.style.effects) effect.type.name}.join(),
      };

      expect(mixes, hasLength(ReadyMadeEffectStyle.values.length));
    });

    test('opens the silent movie at the start and closes it at the end of '
        'the video it goes on', () {
      const videoEnd = Duration(seconds: 20);
      final onVideo = placed(ReadyMadeEffectStyle.silentMovie, videoEnd);
      EditorVideoEffect of(EditorEffectType type) =>
          onVideo.singleWhere((effect) => effect.type == type);

      final opening = of(EditorEffectType.introCircle);
      expect(opening.startTime ?? Duration.zero, equals(Duration.zero));
      expect(opening.endTime, equals(introOutroEffectDuration));

      final closing = of(EditorEffectType.outroCircle);
      expect(closing.startTime, equals(videoEnd - introOutroEffectDuration));
      expect(closing.endTime, isNull);
    });

    test('plays everything but an intro and an outro over the whole video', () {
      for (final style in ReadyMadeEffectStyle.values) {
        for (final effect in style.style.effects) {
          if (effect.type.isIntroOutro) continue;
          expect(effect.startTime, isNull, reason: '$style ${effect.type}');
          expect(effect.endTime, isNull, reason: '$style ${effect.type}');
        }
      }
    });
  });
}
