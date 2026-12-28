// ABOUTME: Tests for EffectStyle: lifting a video's effects off as a style,
// ABOUTME: its JSON round-trip, and placing it on videos of other lengths.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/date_stamp.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_center_path.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  Duration s(num seconds) => Duration(
    microseconds: (seconds * Duration.microsecondsPerSecond).round(),
  );

  EditorVideoEffect effect(
    String id,
    EditorEffectType type, {
    Duration? start,
    Duration? end,
    bool onBeat = false,
    Map<String, Object> settings = const {},
  }) => EditorVideoEffect.of(
    id: id,
    type: type,
    intensity: 0.6,
    startTime: start,
    endTime: end,
    onBeat: onBeat,
    settings: settings,
  );

  const glitch = EditorEffectType.builtIn(VideoEffectType.glitch);
  const strobe = EditorEffectType.builtIn(VideoEffectType.strobe);
  const negativeFlash = EditorEffectType.builtIn(VideoEffectType.negativeFlash);
  const recordedDay = DateStampDefaults(
    day: 20260315,
    layout: DateStampLayout.yearMonthDayDashes,
  );

  String Function() idsFrom(String prefix) {
    var next = 0;
    return () => '$prefix-${++next}';
  }

  group(EffectStyle, () {
    group('toJson and fromJson', () {
      test('round-trips built-in and custom effects with the video end', () {
        final style = EffectStyle(
          effects: [
            effect('a', glitch, onBeat: true),
            effect(
              'b',
              EditorEffectType.camcorder,
              start: Duration.zero,
              end: s(2),
              settings: {EffectSettingKeys.rec: false},
            ).withFades(fadeIn: s(0.5), fadeOut: Duration.zero),
          ],
          videoEnd: s(6),
        );

        expect(EffectStyle.fromJson(style.toJson()), equals(style));
      });

      test('leaves out an effect this build does not know', () {
        final json = EffectStyle(
          effects: [effect('a', glitch)],
          videoEnd: s(6),
        ).toJson();
        (json['effects']! as List).insert(0, {
          'custom': {
            'id': 'divine.fromTheFuture',
            'params': <String, Object>{},
          },
          'id': 'unknown',
        });

        final style = EffectStyle.fromJson(json);

        expect(style?.effects.map((e) => e.type), [glitch]);
      });

      test('reads nothing from a payload without a readable effect', () {
        expect(EffectStyle.fromJson('not a map'), isNull);
        expect(EffectStyle.fromJson({'effects': 'nope'}), isNull);
        expect(EffectStyle.fromJson({'effects': <Object>[]}), isNull);
      });
    });

    group('of', () {
      test('leaves out the shape masks, which outline one video', () {
        const mask = LayerShapeMask(
          shape: LayerShapeMaskShape.ellipse,
          center: Offset(0.25, 0.5),
        );
        final masked = effect('a', glitch).withShapeMask(mask);
        expect(masked.shapeMask, isNotNull);

        final style = EffectStyle.of([masked], videoEnd: s(6));

        expect(style.effects.single.shapeMask, isNull);
        expect(style.effects.single.intensity, masked.intensity);
      });

      test('leaves out the path a centre follows, which tracks one video', () {
        final following =
            effect(
              'a',
              EditorEffectType.swirl,
            ).withCenterPath(
              EffectCenterPath(const [
                (time: Duration.zero, center: Offset(0.2, 0.3)),
                (time: Duration(seconds: 1), center: Offset(0.6, 0.7)),
              ]),
            );
        expect(following.centerPath, isNotNull);

        final style = EffectStyle.of([following], videoEnd: s(6));

        expect(style.effects.single.centerPath, isNull);
        expect(style.effects.single.type, EditorEffectType.swirl);
      });

      test('forgets a date stamp showing the day the video was recorded, and '
          'keeps one the creator picked', () {
        final recorded = effect(
          'a',
          EditorEffectType.camcorder,
          settings: {EffectSettingKeys.date: recordedDay.day},
        );
        final picked = effect(
          'b',
          EditorEffectType.camcorder,
          settings: {EffectSettingKeys.date: 19991231},
        );

        final style = EffectStyle.of(
          [recorded, picked],
          videoEnd: s(6),
          dateStamp: recordedDay,
        );

        expect(
          style.effects.map(
            (e) => e.custom!.params.containsKey(EffectSettingKeys.date),
          ),
          [false, true],
        );
        expect(
          style.effects.last.custom!.params[EffectSettingKeys.date],
          19991231,
        );
      });

      test("forgets a security cam's day and time of day when they were the "
          "video's, and keeps a time the creator picked", () {
        const recordedAt = DateStampDefaults(
          day: 20260315,
          layout: DateStampLayout.yearMonthDayDashes,
          secondOfDay: 51785,
        );
        final recorded = effect(
          'a',
          EditorEffectType.cctv,
          settings: {
            EffectSettingKeys.date: recordedAt.day,
            EffectSettingKeys.time: 51785,
          },
        );
        final picked = effect(
          'b',
          EditorEffectType.cctv,
          settings: {
            EffectSettingKeys.date: recordedAt.day,
            EffectSettingKeys.time: 3600,
          },
        );

        final style = EffectStyle.of(
          [recorded, picked],
          videoEnd: s(6),
          dateStamp: recordedAt,
        );

        expect(style.effects.first.custom!.params, isNot(contains('date')));
        expect(style.effects.first.custom!.params, isNot(contains('time')));
        expect(style.effects.last.custom!.params[EffectSettingKeys.time], 3600);
      });
    });

    group('placedOn', () {
      List<({Duration? start, Duration? end})> windowsOf(
        List<EditorVideoEffect> effects,
      ) => [for (final e in effects) (start: e.startTime, end: e.endTime)];

      test('names every effect anew', () {
        final style = EffectStyle(
          effects: [effect('a', glitch), effect('b', glitch)],
          videoEnd: s(6),
        );

        final placed = style.placedOn(
          videoEnd: s(3),
          createId: idsFrom('new'),
        );

        expect(placed.map((e) => e.id), ['new-1', 'new-2']);
      });

      test('keeps whole-video effects over the whole video, and the length '
          'of an intro from the start and an outro up to the end', () {
        final style = EffectStyle(
          effects: [
            effect('whole', glitch),
            effect(
              'intro',
              EditorEffectType.introFade,
              start: Duration.zero,
              end: s(1),
            ),
            effect('outro', EditorEffectType.outroFade, start: s(5)),
          ],
          videoEnd: s(6),
        );

        final longer = style.placedOn(
          videoEnd: s(12),
          createId: idsFrom('long'),
        );
        final shorter = style.placedOn(
          videoEnd: s(3),
          createId: idsFrom('short'),
        );

        expect(windowsOf(longer), [
          (start: null, end: null),
          (start: Duration.zero, end: s(1)),
          (start: s(11), end: null),
        ]);
        expect(windowsOf(shorter), [
          (start: null, end: null),
          (start: Duration.zero, end: s(1)),
          (start: s(2), end: null),
        ]);
      });

      test('cuts an intro to a video shorter than it', () {
        final style = EffectStyle(
          effects: [
            effect(
              'intro',
              EditorEffectType.introFade,
              start: Duration.zero,
              end: s(2),
            ),
          ],
          videoEnd: s(6),
        );

        final placed = style.placedOn(videoEnd: s(1), createId: idsFrom('x'));

        expect(windowsOf(placed), [(start: Duration.zero, end: s(1))]);
      });

      test('starts an effect in between at the same share of the video, '
          'keeping its length within the video', () {
        final style = EffectStyle(
          effects: [
            effect('middle', glitch, start: s(3), end: s(4)),
            effect('late', glitch, start: s(4), end: s(5.5)),
          ],
          videoEnd: s(6),
        );

        final placed = style.placedOn(videoEnd: s(2), createId: idsFrom('x'));

        expect(windowsOf(placed), [
          (start: s(1), end: s(2)),
          (start: s(0.5), end: s(2)),
        ]);
      });

      test('keeps the windows where they were without both lengths', () {
        final style = EffectStyle(
          effects: [effect('middle', glitch, start: s(3), end: s(4))],
        );

        final placed = style.placedOn(videoEnd: s(2), createId: idsFrom('x'));

        expect(windowsOf(placed), [(start: s(3), end: s(4))]);
      });

      test('lets flashing effects a shorter video pushes together overlap', () {
        final style = EffectStyle(
          effects: [
            effect('first', strobe, start: Duration.zero, end: s(3)),
            effect('second', negativeFlash, start: s(4)),
          ],
          videoEnd: s(6),
        );

        final placed = style.placedOn(videoEnd: s(4), createId: idsFrom('x'));

        // The outro-like flash keeps its two seconds up to the end, inside
        // the first one: flashing effects may overlap like any other.
        expect(windowsOf(placed), [
          (start: Duration.zero, end: s(3)),
          (start: s(2), end: null),
        ]);
        expect(placed.map((e) => e.type), [strobe, negativeFlash]);
      });

      test('keeps effects that read earlier frames a shorter video pushes '
          'together apart', () {
        final style = EffectStyle(
          effects: [
            effect(
              'first',
              EditorEffectType.echo,
              start: Duration.zero,
              end: s(3),
            ),
            effect('second', EditorEffectType.timeWarp, start: s(4)),
          ],
          videoEnd: s(6),
        );

        final placed = style.placedOn(videoEnd: s(4), createId: idsFrom('x'));

        // The outro-like Time effect keeps its two seconds up to the end, so
        // it would start inside the first one; it starts where that one ends.
        expect(windowsOf(placed), [
          (start: Duration.zero, end: s(3)),
          (start: s(3), end: null),
        ]);
        expect(placed.map((e) => e.type), [
          EditorEffectType.echo,
          EditorEffectType.timeWarp,
        ]);
      });

      test('shows the day the video was recorded on a date stamp that '
          'forgot its own', () {
        final style = EffectStyle.of(
          [
            effect(
              'a',
              EditorEffectType.camcorder,
              settings: {EffectSettingKeys.date: recordedDay.day},
            ),
          ],
          videoEnd: s(6),
          dateStamp: recordedDay,
        );
        const otherDay = DateStampDefaults(
          day: 20261201,
          layout: DateStampLayout.yearMonthDayDashes,
        );

        final placed = style.placedOn(
          videoEnd: s(6),
          createId: idsFrom('x'),
          dateStamp: otherDay,
        );

        expect(placed.single.custom!.params[EffectSettingKeys.date], 20261201);
      });

      test('writes the day as the creator does where the style does not say '
          'how, and keeps the format of one that does', () {
        final style = EffectStyle(
          effects: [
            effect('a', EditorEffectType.camcorder),
            effect(
              'b',
              EditorEffectType.cctv,
              settings: {
                EffectSettingKeys.dateFormat:
                    DateStampLayout.yearMonthDayDots.index,
              },
            ),
          ],
          videoEnd: s(6),
        );

        final placed = style.placedOn(
          videoEnd: s(6),
          createId: idsFrom('x'),
          dateStamp: const DateStampDefaults(
            day: 20261202,
            layout: DateStampLayout.monthDayYearSlashes,
          ),
        );

        expect(
          [
            for (final effect in placed)
              effect.custom!.params[EffectSettingKeys.dateFormat],
          ],
          [
            DateStampLayout.monthDayYearSlashes.index,
            DateStampLayout.yearMonthDayDots.index,
          ],
        );
      });

      test("starts a security cam's clock at the time the other video was "
          'recorded at, when the style forgot its own', () {
        const recordedAt = DateStampDefaults(
          day: 20260315,
          layout: DateStampLayout.yearMonthDayDashes,
          secondOfDay: 51785,
        );
        final style = EffectStyle.of(
          [
            effect(
              'a',
              EditorEffectType.cctv,
              settings: {
                EffectSettingKeys.date: recordedAt.day,
                EffectSettingKeys.time: 51785,
              },
            ),
          ],
          videoEnd: s(6),
          dateStamp: recordedAt,
        );
        const otherVideo = DateStampDefaults(
          day: 20261201,
          layout: DateStampLayout.yearMonthDayDashes,
          secondOfDay: 3600,
        );

        final placed = style.placedOn(
          videoEnd: s(6),
          createId: idsFrom('x'),
          dateStamp: otherVideo,
        );

        expect(placed.single.custom!.params[EffectSettingKeys.date], 20261201);
        expect(placed.single.custom!.params[EffectSettingKeys.time], 3600);
      });

      test('keeps the intensity, settings and on-beat choice', () {
        final source = effect('a', glitch, onBeat: true);
        final style = EffectStyle(effects: [source], videoEnd: s(6));

        final placed = style
            .placedOn(videoEnd: s(9), createId: idsFrom('x'))
            .single;

        expect(placed.withId(source.id), equals(source));
      });
    });
  });
}
