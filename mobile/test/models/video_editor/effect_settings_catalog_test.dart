import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/date_stamp.dart';
import 'package:openvine/models/video_editor/drops_effect_settings.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';
import 'package:openvine/models/video_editor/hit_timing_settings.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  group('effectSettingsOf', () {
    test('gives every setting of an effect its own key and a default it '
        'reads back unchanged', () {
      for (final type in EditorEffectType.values) {
        final settings = effectSettingsOf(type);
        expect(
          settings.map((setting) => setting.key).toSet(),
          hasLength(settings.length),
          reason: '$type',
        );
        for (final setting in settings) {
          expect(
            setting.read(setting.defaultParam),
            setting.defaultParam,
            reason: '$type ${setting.key}',
          );
        }
      }
    });

    test('gives the black light one glow slider, from none to twice the '
        'default, stored under the key the native renderers read', () {
      final settings = effectSettingsOf(EditorEffectType.blackLight);
      expect(settings, hasLength(1));
      final glow = settings.single as EffectSliderSetting;
      expect(glow.key, 'glow');
      expect(glow.label, EffectSettingLabel.glow);
      expect(glow.defaultValue, 1);
      expect(glow.min, 0);
      expect(glow.max, 2);
      expect(glow.read(3), 2);
    });

    test('starts the effects that hit at their own timing, within the '
        'range the hits are planned with', () {
      for (final type in EditorEffectType.values) {
        final timing = type.hitTiming;
        if (timing == null) continue;
        final values = effectSettingValuesOf(type, const {});

        expect(
          HitTimingSettings.fromParams(values, defaults: timing),
          timing,
          reason: '$type',
        );
        final duration =
            effectSettingOf(type, HitTimingSettings.hitParam)!
                as EffectSliderSetting;
        expect(duration.read(0), HitTimingSettings.minDuration.inMicroseconds);
        expect(
          duration.read(1e9),
          HitTimingSettings.maxDuration.inMicroseconds,
        );
        final interval =
            effectSettingOf(type, HitTimingSettings.intervalParam)!
                as EffectSliderSetting;
        expect(interval.read(0), HitTimingSettings.minInterval.inMicroseconds);
        expect(
          interval.read(1e9),
          HitTimingSettings.maxInterval.inMicroseconds,
        );
      }
    });

    test('gives the heartbeat its timing and how far it pumps, and nothing '
        'that would swell its vignette further', () {
      expect(
        [
          for (final setting in effectSettingsOf(EditorEffectType.heartbeat))
            setting.key,
        ],
        [
          HitTimingSettings.hitParam,
          HitTimingSettings.repeatParam,
          HitTimingSettings.intervalParam,
          EffectSettingKeys.punch,
        ],
      );
      expect(
        effectSettingValuesOf(EditorEffectType.heartbeat, const {}),
        {
          HitTimingSettings.hitParam: 700000,
          HitTimingSettings.repeatParam: true,
          HitTimingSettings.intervalParam: 700000,
          EffectSettingKeys.punch: 1,
        },
      );
    });

    test('starts the pinch smaller than the fisheye, so it stays inside the '
        'frame, at the same centre', () {
      final fisheye = effectSettingValuesOf(EditorEffectType.fisheye, const {});
      final pinch = effectSettingValuesOf(EditorEffectType.pinch, const {});

      expect(fisheye[EffectSettingKeys.size], 1);
      expect(pinch[EffectSettingKeys.size], 0.5);
      expect(
        pinch[EffectSettingKeys.centerX],
        fisheye[EffectSettingKeys.centerX],
      );
      expect(
        pinch[EffectSettingKeys.centerY],
        fisheye[EffectSettingKeys.centerY],
      );
    });

    test('starts the heat haze and shattered glass at their default size, and '
        'the glass broken in the middle', () {
      expect(effectSettingValuesOf(EditorEffectType.heatHaze, const {}), {
        EffectSettingKeys.size: 1,
        EffectSettingKeys.speed: 1,
      });
      expect(effectSettingValuesOf(EditorEffectType.shatteredGlass, const {}), {
        EffectSettingKeys.centerX: 0.5,
        EffectSettingKeys.centerY: 0.5,
        EffectSettingKeys.size: 1,
      });
    });

    test('frosts the frosted glass from 0.3 to 3 times the default, the range '
        'the native renderers clamp it to, under the Reach label rather than '
        'one that translates to the effect name', () {
      final frost =
          effectSettingsOf(EditorEffectType.frostedGlass).single
              as EffectSliderSetting;

      expect(frost.key, 'frost');
      expect(frost.label, EffectSettingLabel.reach);
      expect(frost.defaultValue, 1);
      expect(frost.min, 0.3);
      expect(frost.max, 3);
    });

    test('starts the tiny planet upright and still, in the ranges the native '
        'renderers clamp it to, spinning whole turns only', () {
      expect(effectSettingValuesOf(EditorEffectType.tinyPlanet, const {}), {
        EffectSettingKeys.size: 1.0,
        EffectSettingKeys.angle: 0.0,
        EffectSettingKeys.spin: 0,
        EffectSettingKeys.direction: 1,
      });
      final settings = {
        for (final setting in effectSettingsOf(EditorEffectType.tinyPlanet))
          setting.key: setting,
      };
      final size = settings[EffectSettingKeys.size]! as EffectSliderSetting;
      expect((size.min, size.max), (0.5, 2.0));
      final angle = settings[EffectSettingKeys.angle]! as EffectSliderSetting;
      expect((angle.min, angle.max), (-180.0, 180.0));
      expect(angle.unit, EffectSliderUnit.degrees);
      final spin = settings[EffectSettingKeys.spin]! as EffectSliderSetting;
      expect((spin.min, spin.max, spin.divisions), (0.0, 3.0, 3));
      expect(spin.read(1.6), 2);
    });

    test('offers the way the tiny planet spins only once it spins', () {
      final direction = effectSettingOf(
        EditorEffectType.tinyPlanet,
        EffectSettingKeys.direction,
      )!;

      expect(
        direction.isShown(const {EffectSettingKeys.spin: 0}, onBeat: false),
        isFalse,
      );
      expect(
        direction.isShown(const {EffectSettingKeys.spin: 1}, onBeat: false),
        isTrue,
      );
    });

    test('starts the handheld sway at its default roll and speed, and the '
        'speed lines white, from the middle, at their default look', () {
      expect(effectSettingValuesOf(EditorEffectType.handheldSway, const {}), {
        EffectSettingKeys.roll: 1,
        EffectSettingKeys.speed: 1,
      });
      expect(effectSettingValuesOf(EditorEffectType.speedLines, const {}), {
        EffectSettingKeys.color: 0xFFFFFFFF,
        EffectSettingKeys.centerX: 0.5,
        EffectSettingKeys.centerY: 0.5,
        EffectSettingKeys.count: 48,
        EffectSettingKeys.width: 1,
        EffectSettingKeys.reach: 0.55,
        EffectSettingKeys.speed: 1,
      });
    });

    // The native SlowZoomVideoEffect reads a negative direction as zooming
    // out, and the point it zooms towards from 0 to 1; how far it zooms is its
    // intensity.
    test('starts the slow zoom zooming in towards the middle, and lets it '
        'zoom out instead', () {
      const type = EditorEffectType.slowZoom;
      final direction =
          effectSettingOf(type, EffectSettingKeys.direction)!
              as EffectChoiceSetting;

      expect(effectSettingValuesOf(type, const {}), {
        EffectSettingKeys.direction: 1,
        EffectSettingKeys.centerX: 0.5,
        EffectSettingKeys.centerY: 0.5,
      });
      expect(direction.choices, [
        (value: 1, label: EffectSettingLabel.zoomIn),
        (value: -1, label: EffectSettingLabel.zoomOut),
      ]);
    });

    test('keeps the speed lines between 16 and 96, whole', () {
      final count =
          effectSettingOf(EditorEffectType.speedLines, EffectSettingKeys.count)!
              as EffectSliderSetting;

      expect(count.read(3), 16);
      expect(count.read(1000), 96);
      expect(count.read(52.4), 52);
    });

    test("shows the speed lines' speed only while they play all the time, as "
        'the beat sets when they rush in', () {
      final speed = effectSettingOf(
        EditorEffectType.speedLines,
        EffectSettingKeys.speed,
      )!;
      final values = effectSettingValuesOf(
        EditorEffectType.speedLines,
        const {},
      );

      expect(speed.isShown(values, onBeat: false), isTrue);
      expect(speed.isShown(values, onBeat: true), isFalse);
    });

    test('starts the drops at their default look', () {
      expect(
        effectSettingValuesOf(EditorEffectType.drops, const {}),
        const DropsEffectSettings().toParams(),
      );
    });

    test("starts every built-in effect at the plugin's own look", () {
      for (final type in VideoEffectType.values) {
        final editorType = EditorEffectType.builtIn(type);
        final params = {
          for (final MapEntry(:key, :value) in effectSettingValuesOf(
            editorType,
            const {},
          ).entries)
            key: (value as num).toDouble(),
        };
        for (final ms in [0, 130, 520, 990, 1700]) {
          final at = Duration(milliseconds: ms);
          expect(
            VideoEffect(type: type, intensity: 0.7, params: params).frameAt(at),
            VideoEffect(type: type, intensity: 0.7).frameAt(at),
            reason: '$type at $ms ms',
          );
        }
      }
    });

    // A slider end the plugin clamps away renders like a value well inside
    // it at every intensity. Steps are coarse because periods round to whole
    // frames and a busy glitch bursts in every window.
    test("keeps every built-in slider within the plugin's range", () {
      List<VideoEffectFrame> framesOf(
        VideoEffectType type,
        double intensity,
        String key,
        double value,
      ) {
        final params = {
          for (final MapEntry(key: name, :value) in effectSettingValuesOf(
            EditorEffectType.builtIn(type),
            {key: value},
          ).entries)
            name: (value as num).toDouble(),
        };
        final effect = VideoEffect(
          type: type,
          intensity: intensity,
          params: params,
        );
        return [
          for (var ms = 0; ms < 8000; ms += 1000 ~/ 24)
            effect.frameAt(Duration(milliseconds: ms)),
        ];
      }

      final deadEnds = [
        for (final type in VideoEffectType.values)
          for (final slider in effectSettingsOf(
            EditorEffectType.builtIn(type),
          ).whereType<EffectSliderSetting>())
            for (final (end, inside) in [
              (slider.max, slider.max - (slider.max - slider.min) / 4),
              (slider.min, slider.min + (slider.max - slider.min) / 4),
            ])
              if ([0.1, 0.4, 0.7, 1.0].every(
                (intensity) => listEquals(
                  framesOf(type, intensity, slider.key, end),
                  framesOf(type, intensity, slider.key, inside),
                ),
              ))
                '${type.name} ${slider.key} at $end',
      ];

      expect(deadEnds, isEmpty);
    });

    test('lets the strobe flash up to eight times a second', () {
      final tempo = effectSettingsOf(
        const EditorEffectType.builtIn(VideoEffectType.strobe),
      ).whereType<EffectSliderSetting>().single;
      final strobe = VideoEffect.strobe(
        params: {
          for (final MapEntry(:key, :value) in effectSettingValuesOf(
            const EditorEffectType.builtIn(VideoEffectType.strobe),
            {tempo.key: tempo.max},
          ).entries)
            key: (value as num).toDouble(),
        },
      );

      // One second, sampled in the middle of each of the plugin's 24 frames.
      var flashes = 0;
      var wasOn = false;
      for (var frame = 0; frame < 24; frame++) {
        final at = Duration(microseconds: (frame + 0.5) * 1e6 ~/ 24);
        final on = strobe.frameAt(at).flash >= 0.5;
        if (on && !wasOn) flashes++;
        wasOn = on;
      }

      expect(flashes, 8);
    });

    // The native PixelSortVideoEffect clamps the length to 0.3–2 and reads
    // directions 0 to 3; a slider or choice past them would do nothing.
    test('starts the pixel sort at mid sensitivity, its default length and '
        'running down, within the range the renderers read', () {
      const type = EditorEffectType.pixelSort;
      final length =
          effectSettingOf(type, EffectSettingKeys.length)!
              as EffectSliderSetting;
      final direction =
          effectSettingOf(type, EffectSettingKeys.direction)!
              as EffectChoiceSetting;

      expect(effectSettingValuesOf(type, const {}), {
        EffectSettingKeys.sensitivity: 0.5,
        EffectSettingKeys.length: 1,
        EffectSettingKeys.direction: 0,
      });
      expect((length.min, length.max), (0.3, 2));
      expect(direction.choices.map((choice) => choice.value), [0, 1, 2, 3]);
    });

    // The native CloneTrailVideoEffect clamps the spacing to 0.4–1.8, five
    // frames apart at 1, and reads no settings of the tape rewind.
    test('starts the clone trail at its default spacing and mid '
        'sensitivity, within the range the renderers read, and gives the '
        'tape rewind none', () {
      const type = EditorEffectType.cloneTrail;
      final spacing =
          effectSettingOf(type, EffectSettingKeys.spacing)!
              as EffectSliderSetting;

      expect(effectSettingValuesOf(type, const {}), {
        EffectSettingKeys.spacing: 1,
        EffectSettingKeys.sensitivity: 0.5,
      });
      expect((spacing.min, spacing.max), (0.4, 1.8));
      expect(effectSettingsOf(EditorEffectType.tapeRewind), isEmpty);
    });

    test('gives each blast a colour of its own', () {
      final colors = {
        for (final type in [
          EditorEffectType.plasma,
          EditorEffectType.energyWave,
          EditorEffectType.smokeBurst,
        ])
          effectSettingDefaultOf<int>(
            type,
            EffectSettingKeys.color,
            fallback: 0,
          ),
      };

      expect(colors, hasLength(3));
      expect(colors, isNot(contains(0)));
    });
  });

  group('effectSettingValuesOf', () {
    test('reads what the params hold, and the defaults for the rest', () {
      final values = effectSettingValuesOf(EditorEffectType.shockwave, const {
        EffectSettingKeys.centerX: 0.2,
        EffectSettingKeys.shake: 9,
        'unrelated': 1,
      });

      expect(values[EffectSettingKeys.centerX], 0.2);
      expect(values[EffectSettingKeys.shake], 2.0);
      expect(values[EffectSettingKeys.centerY], 0.5);
      expect(values, isNot(contains('unrelated')));
    });
  });

  group('particles', () {
    test('give the fireworks, the fog, the butterflies, the flames, the '
        'shooting stars, the paper planes, the streamers, the dandelions, the '
        "bats, the star flight and the colour powder the particles' size, speed "
        'and wind', () {
      for (final type in [
        EditorEffectType.fireworks,
        EditorEffectType.fog,
        EditorEffectType.butterflies,
        EditorEffectType.flames,
        EditorEffectType.shootingStars,
        EditorEffectType.paperPlanes,
        EditorEffectType.streamers,
        EditorEffectType.dandelions,
        EditorEffectType.bats,
        EditorEffectType.starFlight,
        EditorEffectType.colorPowder,
      ]) {
        expect(
          effectSettingsOf(type),
          effectSettingsOf(EditorEffectType.snow),
          reason: type.name,
        );
      }
    });

    test('give the emoji rain an emoji and a direction besides, and the '
        'very settings of the particles, so they carry over', () {
      final settings = effectSettingsOf(EditorEffectType.emojiRain);

      expect(settings.map((setting) => setting.key), [
        EffectSettingKeys.emoji,
        EffectSettingKeys.size,
        EffectSettingKeys.speed,
        EffectSettingKeys.wind,
        EffectSettingKeys.direction,
      ]);
      for (final key in [
        EffectSettingKeys.size,
        EffectSettingKeys.speed,
        EffectSettingKeys.wind,
      ]) {
        expect(
          identical(
            effectSettingOf(EditorEffectType.emojiRain, key),
            effectSettingOf(EditorEffectType.snow, key),
          ),
          isTrue,
          reason: key,
        );
      }
      final direction =
          effectSettingOf(
                EditorEffectType.emojiRain,
                EffectSettingKeys.direction,
              )!
              as EffectChoiceSetting;
      expect(direction.choices.map((choice) => choice.value), [1, -1]);
      expect(direction.defaultValue, 1);
    });

    test('start a new emoji rain at the default emoji, with the picture the '
        'editor drew of it once it has', () {
      expect(
        effectSettingStartsOf(
          EditorEffectType.emojiRain,
        )[EffectSettingKeys.emoji],
        {EffectEmojiSetting.textKey: EffectEmojiSetting.defaultEmoji},
      );
      expect(
        effectSettingStartsOf(
          EditorEffectType.emojiRain,
          emojiImages: const {EffectEmojiSetting.defaultEmoji: 'bGF1Z2g='},
        )[EffectSettingKeys.emoji],
        {
          EffectEmojiSetting.textKey: EffectEmojiSetting.defaultEmoji,
          EffectEmojiSetting.imageKey: 'bGF1Z2g=',
        },
      );
    });

    test('keep the emoji an emoji rain stores, with its own picture', () {
      final values = effectSettingValuesOf(
        EditorEffectType.emojiRain,
        const {
          EffectSettingKeys.emoji: {'text': '🍕', 'image': 'cGl6emE='},
        },
        emojiImages: const {EffectEmojiSetting.defaultEmoji: 'bGF1Z2g='},
      );

      expect(values[EffectSettingKeys.emoji], {
        'text': '🍕',
        'image': 'cGl6emE=',
      });
    });
  });

  group('effectSettingStartsOf', () {
    const dateStamp = DateStampDefaults(
      day: 19981224,
      layout: DateStampLayout.monthDayYearSlashes,
    );

    test("starts a camcorder's date stamp at the day the video was recorded, "
        "written the creator's way", () {
      final starts = effectSettingStartsOf(
        EditorEffectType.camcorder,
        dateStamp: dateStamp,
      );

      expect(starts[EffectSettingKeys.date], 19981224);
      expect(
        starts[EffectSettingKeys.dateFormat],
        DateStampLayout.monthDayYearSlashes.index,
      );
      expect(starts[EffectSettingKeys.rec], isTrue);
      expect(starts[EffectSettingKeys.stamp], isTrue);
      expect(starts[EffectSettingKeys.grain], 1.0);
    });

    test("starts a security cam's timestamp at the day and time of day the "
        "video was recorded, written the creator's way", () {
      final starts = effectSettingStartsOf(
        EditorEffectType.cctv,
        dateStamp: const DateStampDefaults(
          day: 19981224,
          layout: DateStampLayout.yearMonthDayDashes,
          secondOfDay: 51785,
        ),
      );

      expect(starts[EffectSettingKeys.date], 19981224);
      expect(starts[EffectSettingKeys.time], 51785);
      expect(
        starts[EffectSettingKeys.dateFormat],
        DateStampLayout.yearMonthDayDashes.index,
      );
      expect(starts[EffectSettingKeys.stamp], isTrue);
    });

    test('starts the clock at midnight while the editor does not know the '
        'time of day', () {
      final starts = effectSettingStartsOf(
        EditorEffectType.cctv,
        dateStamp: dateStamp,
      );

      expect(starts[EffectSettingKeys.date], 19981224);
      expect(starts[EffectSettingKeys.time], 0);
    });

    test('starts every other setting at its default', () {
      for (final type in EditorEffectType.values) {
        final starts = effectSettingStartsOf(type, dateStamp: dateStamp);
        for (final setting in effectSettingsOf(type)) {
          if (setting is EffectDateSetting ||
              setting is EffectDateFormatSetting) {
            continue;
          }
          expect(
            starts[setting.key],
            setting.defaultParam,
            reason: '$type ${setting.key}',
          );
        }
      }
    });

    test('starts at the defaults while the editor has not said', () {
      final starts = effectSettingStartsOf(EditorEffectType.camcorder);

      expect(starts[EffectSettingKeys.date], 0);
      expect(starts[EffectSettingKeys.dateFormat], 0);
    });

    test('is what the values read where the params hold nothing', () {
      final values = effectSettingValuesOf(
        EditorEffectType.camcorder,
        const {EffectSettingKeys.date: 20261202},
        dateStamp: dateStamp,
      );

      expect(values[EffectSettingKeys.date], 20261202);
      expect(
        values[EffectSettingKeys.dateFormat],
        DateStampLayout.monthDayYearSlashes.index,
      );
    });
  });

  group('camcorder and handheld screen settings', () {
    test("show the camcorder's date only while its stamp shows, and its "
        'colour while the REC or the stamp does', () {
      final settings = {
        for (final setting in effectSettingsOf(EditorEffectType.camcorder))
          setting.key: setting,
      };
      final shown = effectSettingValuesOf(EditorEffectType.camcorder, const {});
      final noStamp = effectSettingValuesOf(EditorEffectType.camcorder, const {
        EffectSettingKeys.stamp: false,
      });
      final nothing = effectSettingValuesOf(EditorEffectType.camcorder, const {
        EffectSettingKeys.stamp: false,
        EffectSettingKeys.rec: false,
      });

      for (final key in [
        EffectSettingKeys.date,
        EffectSettingKeys.dateFormat,
      ]) {
        expect(settings[key]!.isShown(shown, onBeat: false), isTrue);
        expect(settings[key]!.isShown(noStamp, onBeat: false), isFalse);
      }
      final color = settings[EffectSettingKeys.color]!;
      expect(color.isShown(noStamp, onBeat: false), isTrue);
      expect(color.isShown(nothing, onBeat: false), isFalse);
    });

    test('start the handheld screen in pea green', () {
      final starts = effectSettingStartsOf(EditorEffectType.handheld);

      expect(starts[EffectSettingKeys.color], 0xFF9BBC0F);
      expect(starts[EffectSettingKeys.color2], 0xFF0F380F);
      expect(starts[EffectSettingKeys.size], 1.0);
      expect(starts[EffectSettingKeys.pixelGrid], 1.0);
    });
  });

  group('film burn, LED wall and security cam settings', () {
    test('let the film burn shuffle where its holes open', () {
      final settings = effectSettingsOf(EditorEffectType.filmBurn);

      expect(settings.single, isA<EffectShuffleSetting>());
      expect(settings.single.key, DropsEffectSettings.seedParam);
    });

    test("keep the LED wall's lights between half and two and a half times "
        'their default size', () {
      final size = effectSettingsOf(EditorEffectType.ledWall).single;

      expect(size.key, EffectSettingKeys.size);
      expect(size.defaultParam, 1.0);
      expect(size.read(0.1), 0.5);
      expect(size.read(4), 2.5);
    });

    test("show the security cam's day, time and format only while its "
        'timestamp shows, and its tint and noise always', () {
      final settings = {
        for (final setting in effectSettingsOf(EditorEffectType.cctv))
          setting.key: setting,
      };
      final shown = effectSettingValuesOf(EditorEffectType.cctv, const {});
      final noStamp = effectSettingValuesOf(EditorEffectType.cctv, const {
        EffectSettingKeys.stamp: false,
      });

      for (final key in [
        EffectSettingKeys.date,
        EffectSettingKeys.time,
        EffectSettingKeys.dateFormat,
      ]) {
        expect(settings[key]!.isShown(shown, onBeat: false), isTrue);
        expect(settings[key]!.isShown(noStamp, onBeat: false), isFalse);
      }
      for (final key in [EffectSettingKeys.tint, EffectSettingKeys.grain]) {
        expect(settings[key]!.isShown(noStamp, onBeat: false), isTrue);
      }
    });

    test('start the security cam faintly green, at its default noise', () {
      final starts = effectSettingStartsOf(EditorEffectType.cctv);

      expect(starts[EffectSettingKeys.tint], 0.35);
      expect(starts[EffectSettingKeys.grain], 1.0);
    });
  });

  group('instant photo, webcam, broken screen and scene settings', () {
    // Each slider's default, smallest and largest value; the native renderers
    // clamp to the same range.
    final sliders = {
      EditorEffectType.instantPhoto: {
        EffectSettingKeys.develop: (2.0, 0.0, 5.0),
      },
      EditorEffectType.webcam: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
        EffectSettingKeys.grain: (1.0, 0.0, 2.0),
      },
      EditorEffectType.brokenScreen: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
        EffectSettingKeys.density: (1.0, 0.0, 2.0),
      },
      EditorEffectType.digitalRain: {
        EffectSettingKeys.size: (1.0, 0.5, 2.5),
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.chalkboard: {
        EffectSettingKeys.outline: (1.0, 0.0, 2.0),
      },
      EditorEffectType.underwater: {
        EffectSettingKeys.depth: (1.0, 0.0, 2.0),
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.blackHole: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.insectEye: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
      },
      EditorEffectType.starGlint: {
        EffectSettingKeys.length: (1.0, 0.3, 2.0),
        EffectSettingKeys.sensitivity: (0.5, 0.0, 1.0),
        EffectSettingKeys.angle: (20.0, -45.0, 45.0),
      },
      EditorEffectType.tilt3d: {
        EffectSettingKeys.angle: (16.0, 5.0, 30.0),
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.frozenWindow: {
        EffectSettingKeys.length: (1.0, 0.3, 2.0),
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.pixelDust: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.robotVision: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
      },
      EditorEffectType.knitted: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
      },
      EditorEffectType.lineRelief: {
        EffectSettingKeys.spacing: (1.0, 0.5, 2.0),
      },
      EditorEffectType.funhouseMirror: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.mirrorLake: {
        EffectSettingKeys.position: (0.42, 0.15, 0.8),
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.frost: {
        EffectSettingKeys.develop: (2.0, 0.0, 5.0),
      },
      EditorEffectType.neonFrame: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
      },
      EditorEffectType.passingCar: {
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.timeMirror: {
        EffectSettingKeys.delay: (1.0, 0.34, 3.0),
      },
      EditorEffectType.photoRain: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.scratchArt: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
      },
      EditorEffectType.vinyl: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.sandstorm: {
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.fourSeasons: {
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.snowCover: {
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.burningMotion: {
        EffectSettingKeys.sensitivity: (0.5, 0.0, 1.0),
        EffectSettingKeys.size: (1.0, 0.5, 1.5),
        // Any faster, the flames flash where the whole picture moves.
        EffectSettingKeys.speed: (1.0, 0.0, 2.0),
      },
      EditorEffectType.emojiMosaic: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
      },
      EditorEffectType.sandDrawing: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.ghosts: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.sparkler: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.endlessZoom: {
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
        EffectSettingKeys.angle: (0.0, -45.0, 45.0),
      },
      EditorEffectType.zoetrope: {
        // Any faster, the pictures flash as they pass.
        EffectSettingKeys.speed: (1.0, 0.0, 1.5),
      },
      EditorEffectType.doodleNotebook: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
      },
      EditorEffectType.heartBokeh: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
        EffectSettingKeys.sensitivity: (0.5, 0.0, 1.0),
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
      EditorEffectType.confettiCannon: {
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
        EffectSettingKeys.reach: (1.0, 0.5, 1.3),
      },
      EditorEffectType.lenticular: {
        EffectSettingKeys.delay: (1.0, 0.34, 3.0),
        EffectSettingKeys.size: (1.0, 0.5, 2.0),
        EffectSettingKeys.speed: (1.0, 0.0, 3.0),
      },
    };

    test('start at their defaults, in the ranges the native renderers clamp '
        'them to', () {
      for (final MapEntry(key: type, value: expected) in sliders.entries) {
        final settings = effectSettingsOf(
          type,
        ).whereType<EffectSliderSetting>();
        expect(
          {
            for (final setting in settings)
              if (setting.key != EffectSettingKeys.centerX &&
                  setting.key != EffectSettingKeys.centerY)
                setting.key: (setting.defaultValue, setting.min, setting.max),
          },
          expected,
          reason: type.name,
        );
      }
    });

    test('place the broken screen, the black hole and the robot vision in the '
        'middle', () {
      for (final type in [
        EditorEffectType.brokenScreen,
        EditorEffectType.blackHole,
        EditorEffectType.robotVision,
      ]) {
        final values = effectSettingValuesOf(type, const {});
        expect(values[EffectSettingKeys.centerX], 0.5, reason: type.name);
        expect(values[EffectSettingKeys.centerY], 0.5, reason: type.name);
      }
    });
  });

  group('cube and sparkler settings', () {
    List<double> valuesOf(EditorEffectType type, String key) => [
      for (final choice
          in (effectSettingOf(type, key)! as EffectChoiceSetting).choices)
        choice.value.toDouble(),
    ];

    test('turn the cube to the right unless the creator turns it left', () {
      expect(effectSettingStartsOf(EditorEffectType.videoCube), {
        EffectSettingKeys.direction: 1,
      });
      expect(
        valuesOf(EditorEffectType.videoCube, EffectSettingKeys.direction),
        [1, -1],
      );
    });

    // The native SparklerVideoEffect knows the figures 0 to 2.
    test('draw a heart in the middle, or a loop or a star', () {
      final starts = effectSettingStartsOf(EditorEffectType.sparkler);

      expect(starts[EffectSettingKeys.figure], 0);
      expect(starts[EffectSettingKeys.centerX], 0.5);
      expect(starts[EffectSettingKeys.centerY], 0.5);
      expect(
        valuesOf(EditorEffectType.sparkler, EffectSettingKeys.figure),
        [0, 1, 2],
      );
    });
  });

  group('endless zoom, zoetrope and doodle notebook settings', () {
    EffectChoiceSetting directionOf(EditorEffectType type) =>
        effectSettingOf(type, EffectSettingKeys.direction)!
            as EffectChoiceSetting;

    test('fly into the print, and show pictures that run to the right, unless '
        'the creator turns them round', () {
      expect(
        [
          for (final choice in directionOf(
            EditorEffectType.endlessZoom,
          ).choices)
            (choice.value, choice.label),
        ],
        [(1, EffectSettingLabel.zoomIn), (-1, EffectSettingLabel.zoomOut)],
      );
      expect(
        [
          for (final choice in directionOf(EditorEffectType.zoetrope).choices)
            (choice.value, choice.label),
        ],
        [(1, EffectSettingLabel.right), (-1, EffectSettingLabel.left)],
      );
      expect(directionOf(EditorEffectType.endlessZoom).defaultValue, 1);
      expect(directionOf(EditorEffectType.zoetrope).defaultValue, 1);
    });

    // The native renderers fall back to the same colours.
    test('start with a red drum and blue ink', () {
      expect(
        effectSettingStartsOf(
          EditorEffectType.zoetrope,
        )[EffectSettingKeys.color],
        0xFF700B13,
      );
      expect(
        effectSettingStartsOf(
          EditorEffectType.doodleNotebook,
        )[EffectSettingKeys.color],
        0xFF172B9E,
      );
    });
  });

  group('colour splash settings', () {
    test('start on red, with a range that keeps the reds but not the '
        'oranges', () {
      final starts = effectSettingStartsOf(EditorEffectType.colorSplash);

      expect(starts, {
        EffectSettingKeys.color: 0xFFE0242C,
        EffectSettingKeys.range: 15.0,
        EffectSettingKeys.softness: 10.0,
      });
    });

    test('pick their colour off the picture, and only theirs', () {
      final color = effectSettingOf(
        EditorEffectType.colorSplash,
        EffectSettingKeys.color,
      );
      expect(color, isA<EffectColorSetting>());
      expect((color! as EffectColorSetting).picksFromPicture, isTrue);
      for (final type in EditorEffectType.values) {
        if (type == EditorEffectType.colorSplash) continue;
        for (final setting in effectSettingsOf(type)) {
          if (setting is EffectColorSetting) {
            expect(setting.picksFromPicture, isFalse, reason: type.name);
          }
        }
      }
    });

    test('keep the range to a quarter of the wheel either side and the '
        'softness to an eighth', () {
      final values = effectSettingValuesOf(EditorEffectType.colorSplash, {
        EffectSettingKeys.range: 400,
        EffectSettingKeys.softness: -5,
      });

      expect(values[EffectSettingKeys.range], 90.0);
      expect(values[EffectSettingKeys.softness], 0.0);
    });
  });

  group('stylized look and rainbow cycle settings', () {
    test('leave cyberpunk and vaporwave with their intensity alone, as the '
        'other looks are', () {
      expect(effectSettingsOf(EditorEffectType.cyberpunk), isEmpty);
      expect(effectSettingsOf(EditorEffectType.vaporwave), isEmpty);
    });

    test('turn the rainbow cycle at its own pace unless the creator speeds '
        'it up or slows it down, but never stop it', () {
      expect(effectSettingStartsOf(EditorEffectType.rainbowCycle), {
        EffectSettingKeys.speed: 1.0,
      });
      final values = effectSettingValuesOf(EditorEffectType.rainbowCycle, {
        EffectSettingKeys.speed: 0,
      });
      expect(values[EffectSettingKeys.speed], 0.25);
      final fastest = effectSettingValuesOf(EditorEffectType.rainbowCycle, {
        EffectSettingKeys.speed: 10,
      });
      // The native RainbowCycle caps its pace at three times the default,
      // which keeps a red picture from flashing; see rainbow_cycle_test.dart.
      expect(fastest[EffectSettingKeys.speed], 3.0);
    });
  });

  group('circle shape settings', () {
    test('let the circle intro and outro, and no other intro or outro, open '
        'and close in one of the mask shapes, starting as a circle', () {
      for (final type in EditorEffectType.values.where((t) => t.isIntroOutro)) {
        final circle = type.introOutroLook == IntroOutroLook.circle;
        expect(
          effectSettingsOf(type).map((setting) => setting.key),
          circle ? [EffectSettingKeys.iris] : isEmpty,
          reason: type.name,
        );
      }
      final iris =
          effectSettingOf(EditorEffectType.introCircle, EffectSettingKeys.iris)!
              as EffectChoiceSetting;
      expect(
        iris.choices.map((choice) => (choice.value, choice.label.name)),
        IrisShape.values.map((shape) => (shape.index, shape.name)),
      );
      expect(
        effectSettingStartsOf(EditorEffectType.outroCircle),
        {EffectSettingKeys.iris: IrisShape.circle.index},
      );
    });

    test('read a circle saved before there were shapes, or one with a shape '
        'that does not exist, as a circle', () {
      for (final params in [
        <String, Object?>{},
        <String, Object?>{EffectSettingKeys.iris: 9},
        <String, Object?>{EffectSettingKeys.iris: 'heart'},
      ]) {
        expect(
          effectSettingValuesOf(EditorEffectType.introCircle, params),
          {EffectSettingKeys.iris: IrisShape.circle.index},
          reason: '$params',
        );
      }
      expect(
        effectSettingValuesOf(EditorEffectType.outroCircle, {
          EffectSettingKeys.iris: IrisShape.star.index,
        }),
        {EffectSettingKeys.iris: IrisShape.star.index},
      );
    });
  });

  group('effectSettingDefaultOf', () {
    test('falls back for an effect without the setting', () {
      expect(
        effectSettingDefaultOf<double>(
          EditorEffectType.subwoofer,
          EffectSettingKeys.punch,
          fallback: 1,
        ),
        1,
      );
      expect(
        effectSettingDefaultOf<double>(
          EditorEffectType.subwoofer,
          EffectSettingKeys.reach,
          fallback: 0,
        ),
        1,
      );
    });
  });
}
