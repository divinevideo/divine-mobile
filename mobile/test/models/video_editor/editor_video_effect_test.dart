import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/date_stamp.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_center_path.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';
import 'package:openvine/models/video_editor/effect_sound_band.dart';
import 'package:openvine/models/video_editor/hit_timing_settings.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/utils/audio_band_energies.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  group(EditorVideoEffect, () {
    const zoom = VideoEffect.zoomPulse(intensity: 0.5);

    test('stores onBeat only when it is on, and reads it back', () {
      const onBeat = EditorVideoEffect(id: 'zoom', effect: zoom, onBeat: true);
      const continuous = EditorVideoEffect(id: 'zoom', effect: zoom);

      expect(onBeat.toMap()[EditorVideoEffect.onBeatKey], isTrue);
      expect(continuous.toMap(), isNot(contains(EditorVideoEffect.onBeatKey)));
      for (final entry in [onBeat, continuous]) {
        expect(
          EditorVideoEffect.fromMap(entry.toMap(), fallbackId: 'other'),
          entry,
        );
      }
    });

    test('keeps built-in settings and onBeat when it is moved', () {
      const effect = VideoEffect.zoomPulse(
        intensity: 0.5,
        params: {VideoEffectParams.tempo: 1.5},
      );
      const entry = EditorVideoEffect(id: 'zoom', effect: effect, onBeat: true);

      final moved = entry.retimed(
        startTime: const Duration(seconds: 1),
        endTime: const Duration(seconds: 2),
      );

      expect(moved.onBeat, isTrue);
      expect(moved.effect!.params, effect.params);
    });
  });

  group('withoutExclusiveOverlaps', () {
    Duration s(num seconds) => Duration(milliseconds: (seconds * 1000).round());

    EditorVideoEffect effect(
      String id,
      EditorEffectType type, [
      Duration? start,
      Duration? end,
    ]) => EditorVideoEffect.of(
      id: id,
      type: type,
      intensity: 0.6,
      startTime: start,
      endTime: end,
    );

    List<(String, Duration?, Duration?)> windows(
      List<EditorVideoEffect> effects,
    ) => [
      for (final e in effects) (e.id, e.startTime, e.endTime),
    ];

    var created = 0;
    String createId() => 'piece-${created++}';

    setUp(() => created = 0);

    test('leaves effects alone when the kept one reads no earlier frames', () {
      final effects = [
        effect('glitch', const EditorEffectType.builtIn(.glitch)),
        effect('echo', EditorEffectType.echo),
      ];

      expect(
        withoutExclusiveOverlaps(
          effects,
          keepId: 'glitch',
          createId: createId,
        ),
        isNull,
      );
    });

    test('leaves effects alone when no other Time effect overlaps', () {
      final effects = [
        effect('echo', EditorEffectType.echo, s(0), s(2)),
        effect('timeWarp', EditorEffectType.timeWarp, s(2), s(4)),
        effect('vignette', const EditorEffectType.builtIn(.vignette)),
      ];

      expect(
        withoutExclusiveOverlaps(
          effects,
          keepId: 'echo',
          createId: createId,
        ),
        isNull,
      );
    });

    test('a whole-video Time effect replaces every other one', () {
      final effects = [
        effect('timeWarp', EditorEffectType.timeWarp, s(1), s(3)),
        effect('vignette', const EditorEffectType.builtIn(.vignette)),
        effect('echo', EditorEffectType.echo),
      ];

      final result = withoutExclusiveOverlaps(
        effects,
        keepId: 'echo',
        createId: createId,
      )!;

      expect(result.map((e) => e.id), ['vignette', 'echo']);
    });

    test('keeps the fade in before the kept window and the fade out after '
        'it', () {
      final effects = [
        effect(
          'echo',
          EditorEffectType.echo,
          s(0),
          s(6),
        ).withFades(fadeIn: s(1), fadeOut: s(2)),
        effect('timeWarp', EditorEffectType.timeWarp, s(2), s(3)),
      ];

      final result = withoutExclusiveOverlaps(
        effects,
        keepId: 'timeWarp',
        createId: createId,
      )!;

      expect(
        [for (final e in result) (e.id, e.fadeIn, e.fadeOut)],
        [
          ('echo', s(1), Duration.zero),
          ('piece-0', Duration.zero, s(2)),
          ('timeWarp', Duration.zero, Duration.zero),
        ],
      );
    });

    test('cuts the other effect around the kept window and keeps its open '
        'end', () {
      final effects = [
        effect('echo', EditorEffectType.echo, s(0)),
        effect('timeWarp', EditorEffectType.timeWarp, s(2), s(3)),
      ];

      final result = withoutExclusiveOverlaps(
        effects,
        keepId: 'timeWarp',
        createId: createId,
      )!;

      expect(windows(result), [
        ('echo', s(0), s(2)),
        ('piece-0', s(3), null),
        ('timeWarp', s(2), s(3)),
      ]);
      expect(result[1].type, EditorEffectType.echo);
    });

    test('keeps both pieces of a cut effect on the beat on the beat', () {
      final result = withoutExclusiveOverlaps(
        [
          EditorVideoEffect.of(
            id: 'stutter',
            type: EditorEffectType.stutter,
            intensity: 0.6,
            onBeat: true,
          ),
          effect('timeWarp', EditorEffectType.timeWarp, s(2), s(3)),
        ],
        keepId: 'timeWarp',
        createId: createId,
      )!;

      expect(windows(result), [
        ('stutter', Duration.zero, s(2)),
        ('piece-0', s(3), null),
        ('timeWarp', s(2), s(3)),
      ]);
      expect([for (final e in result) e.onBeat], [true, true, false]);
    });

    test('drops a leftover piece too short to see', () {
      final effects = [
        effect('echo', EditorEffectType.echo, s(0.95), s(3.05)),
        effect('timeWarp', EditorEffectType.timeWarp, s(1), s(3)),
      ];

      final result = withoutExclusiveOverlaps(
        effects,
        keepId: 'timeWarp',
        createId: createId,
      )!;

      expect(result.map((e) => e.id), ['timeWarp']);
    });
  });

  group('withoutExclusiveOverlaps with Time effects', () {
    Duration s(num seconds) => Duration(milliseconds: (seconds * 1000).round());

    EditorVideoEffect time(
      String id,
      EditorEffectType type, {
      Duration? start,
      Duration? end,
      bool onBeat = false,
    }) => EditorVideoEffect.of(
      id: id,
      type: type,
      intensity: 0.6,
      startTime: start,
      endTime: end,
      onBeat: onBeat,
    );

    test('cuts another Time effect out of the window of a Time effect, and '
        'leaves flashing and other effects alone', () {
      final result = withoutExclusiveOverlaps(
        [
          time('echo', EditorEffectType.echo),
          time(
            'stutter',
            EditorEffectType.stutter,
            start: s(2),
            end: s(4),
            onBeat: true,
          ),
          const EditorVideoEffect(id: 'strobe', effect: VideoEffect.strobe()),
          time('comic', EditorEffectType.comic),
        ],
        keepId: 'stutter',
        createId: () => 'piece',
      );

      expect(
        [for (final e in result!) (e.id, e.startTime, e.endTime)],
        [
          ('echo', Duration.zero, s(2)),
          ('piece', s(4), null),
          ('stutter', s(2), s(4)),
          ('strobe', null, null),
          ('comic', null, null),
        ],
      );
      final piece = result.firstWhere((e) => e.id == 'piece');
      expect(piece.type, EditorEffectType.echo);
      expect(piece.intensity, 0.6);
    });

    test('a flashing effect leaves Time effects alone', () {
      expect(
        withoutExclusiveOverlaps(
          [
            time('echo', EditorEffectType.echo),
            const EditorVideoEffect(id: 'strobe', effect: VideoEffect.strobe()),
          ],
          keepId: 'strobe',
          createId: () => 'piece',
        ),
        isNull,
      );
    });

    test('keeps settings in both pieces of a cut exclusive effect', () {
      for (final entry in [
        EditorVideoEffect.of(
          id: 'echo',
          type: EditorEffectType.echo,
          intensity: 0.6,
          settings: const {EffectSettingKeys.spacing: 1.8},
        ),
      ]) {
        final result = withoutExclusiveOverlaps(
          [
            entry,
            EditorVideoEffect.of(
              id: 'replacement',
              type: entry.type,
              intensity: 1,
              startTime: s(2),
              endTime: s(4),
            ),
          ],
          keepId: 'replacement',
          createId: () => 'tail',
        )!;

        expect(result[0].endTime, s(2));
        expect(result[1].startTime, s(4));
        expect(result[1].endTime, isNull);
        for (final piece in result.take(2)) {
          expect(
            piece.effect?.params ?? piece.custom!.params,
            entry.effect?.params ?? entry.custom!.params,
            reason: '${entry.type.name} ${piece.id}',
          );
        }
      }
    });

    test('groups the Time effects with the datamosh and the burning motion, '
        'and no other', () {
      for (final type in EditorEffectType.values) {
        expect(
          type.exclusiveGroup,
          type.category == EditorEffectCategory.time ||
                  type == EditorEffectType.datamosh ||
                  type == EditorEffectType.burningMotion
              ? EditorEffectExclusiveGroup.earlierFrames
              : isNull,
          reason: type.name,
        );
      }
    });
  });

  group('withoutExclusiveOverlaps with flashing effects', () {
    test('lets flashing effects overlap each other', () {
      Duration s(int seconds) => Duration(seconds: seconds);
      final effects = [
        const EditorVideoEffect(id: 'strobe', effect: VideoEffect.strobe()),
        EditorVideoEffect(
          id: 'negative',
          effect: VideoEffect.negativeFlash(startTime: s(1), endTime: s(3)),
        ),
        EditorVideoEffect.of(
          id: 'lightning',
          type: EditorEffectType.lightning,
          intensity: 0.4,
          startTime: s(2),
          endTime: s(4),
        ),
        EditorVideoEffect.of(
          id: 'police',
          type: EditorEffectType.policeLights,
          intensity: 0.7,
          startTime: s(1),
          endTime: s(3),
        ),
        EditorVideoEffect.of(
          id: 'plasma',
          type: EditorEffectType.plasma,
          intensity: 1,
        ),
      ];

      for (final effect in effects) {
        expect(
          withoutExclusiveOverlaps(
            effects,
            keepId: effect.id,
            createId: () => 'piece',
          ),
          isNull,
          reason: effect.id,
        );
      }
    });
  });

  group('requiredContentLabelsForEffects', () {
    test('requires the flashing lights warning for a flashing effect', () {
      expect(
        requiredContentLabelsForEffects(const [
          VideoEffect.vignette(),
          VideoEffect.negativeFlash(startTime: Duration(seconds: 2)),
        ]),
        {ContentLabel.flashingLights},
      );
    });

    test('requires nothing without a flashing effect, or with one switched '
        'off', () {
      expect(
        requiredContentLabelsForEffects(const [
          VideoEffect.glitch(),
          VideoEffect.strobe(intensity: 0),
        ]),
        isEmpty,
      );
    });

    test('requires the flashing lights warning for lightning', () {
      expect(
        requiredContentLabelsForEffects(
          const [VideoEffect.vignette()],
          customEffects: [
            EditorVideoEffect.of(
              id: 'lightning',
              type: EditorEffectType.lightning,
              intensity: 0.5,
            ).custom!,
          ],
        ),
        {ContentLabel.flashingLights},
      );
    });

    test('requires the flashing lights warning for a blast', () {
      expect(
        requiredContentLabelsForEffects(
          const [],
          customEffects: [
            EditorVideoEffect.of(
              id: 'smoke',
              type: EditorEffectType.smokeBurst,
              intensity: 0.5,
            ).custom!,
          ],
        ),
        {ContentLabel.flashingLights},
      );
    });

    test('requires the flashing lights warning for the police lights, but not '
        'for the lens flare', () {
      CustomVideoEffect custom(EditorEffectType type) => EditorVideoEffect.of(
        id: type.name,
        type: type,
        intensity: 0.5,
      ).custom!;

      expect(
        requiredContentLabelsForEffects(
          const [],
          customEffects: [custom(EditorEffectType.policeLights)],
        ),
        {ContentLabel.flashingLights},
      );
      expect(
        requiredContentLabelsForEffects(
          const [],
          customEffects: [custom(EditorEffectType.lensFlare)],
        ),
        isEmpty,
      );
    });

    test('requires nothing for lightning switched off, or for disco and '
        'laser on the beat', () {
      expect(
        requiredContentLabelsForEffects(
          const [],
          customEffects: [
            for (final (type, intensity) in [
              (EditorEffectType.lightning, 0.0),
              (EditorEffectType.disco, 1.0),
              (EditorEffectType.laser, 1.0),
            ])
              EditorVideoEffect.of(
                id: type.name,
                type: type,
                intensity: intensity,
                onBeat: true,
              ).custom!,
          ],
        ),
        isEmpty,
      );
    });
  });

  group('videoEffectsOnOutput', () {
    DivineVideoClip clip(
      String id, {
      ClipTransition? transition,
      Duration duration = const Duration(seconds: 3),
    }) => DivineVideoClip(
      id: id,
      video: EditorVideo.file('${Directory.systemTemp.path}/$id.mp4'),
      duration: duration,
      recordedAt: DateTime(2026),
      targetAspectRatio: model.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
      transition: transition,
    );

    // Two 3 s clips, so 6 s of editor timeline.
    final plain = TransitionTimelineMap.fromClips([clip('a'), clip('b')]);
    // The same joined by a 400 ms dissolve: 5.6 s of exported video.
    final compressed = TransitionTimelineMap.fromClips([
      clip(
        'a',
        transition: const ClipTransition(
          type: ClipTransitionType.dissolve,
          duration: Duration(milliseconds: 400),
        ),
      ),
      clip('b'),
    ]);

    Duration ms(int milliseconds) => Duration(milliseconds: milliseconds);

    test('leaves an effect over the whole video open at both ends', () {
      expect(
        videoEffectsOnOutput(const [
          EditorVideoEffect(
            id: 'pixelate',
            effect: VideoEffect.pixelate(intensity: 0.3),
          ),
        ], compressed),
        const [VideoEffect.pixelate(intensity: 0.3)],
      );
    });

    test('moves the window onto the shorter exported video', () {
      final onOutput = videoEffectsOnOutput(const [
        EditorVideoEffect(
          id: 'glitch',
          effect: VideoEffect.glitch(
            intensity: 0.8,
            startTime: Duration.zero,
            endTime: Duration(seconds: 4),
          ),
        ),
      ], compressed).single;

      expect(onOutput.type, VideoEffectType.glitch);
      expect(onOutput.intensity, 0.8);
      expect(onOutput.startTime, Duration.zero);
      expect(onOutput.endTime, ms(3600));
    });

    /// [effects] on the output axis, as the timeline would hold them.
    List<VideoEffect> mapped(
      List<VideoEffect> effects,
      TransitionTimelineMap map,
    ) => videoEffectsOnOutput([
      for (final (index, effect) in effects.indexed)
        EditorVideoEffect(id: 'effect_$index', effect: effect),
    ], map);

    test('keeps the params of every effect, on its own clock or on the '
        'beat', () {
      const params = {VideoEffectParams.tempo: 0.5};
      final onOutput = mapped([
        const VideoEffect.strobe(params: params),
        const VideoEffect.glitch(
          startTime: Duration(milliseconds: 1300),
          params: {VideoEffectParams.distance: 2},
        ),
      ], compressed);

      expect(onOutput.first.params, params);
      expect(onOutput.last.params, {VideoEffectParams.distance: 2});
      final onBeat = videoEffectsOnOutput(
        [
          const EditorVideoEffect(
            id: 'pulse',
            effect: VideoEffect.zoomPulse(params: params),
            onBeat: true,
          ),
        ],
        plain,
        beats: [ms(500), ms(1500)],
      );
      expect(onBeat.single.params, params);
    });

    test('keeps a flashing effect where it starts and ends', () {
      final onOutput = mapped([
        const VideoEffect.strobe(
          startTime: Duration(milliseconds: 1300),
          endTime: Duration(milliseconds: 1900),
        ),
        const VideoEffect.negativeFlash(
          startTime: Duration(milliseconds: 2100),
          endTime: Duration(milliseconds: 4400),
        ),
      ], plain);

      expect(onOutput, [
        VideoEffect.strobe(startTime: ms(1300), endTime: ms(1900)),
        VideoEffect.negativeFlash(startTime: ms(2100), endTime: ms(4400)),
      ]);
    });

    test('lets a flashing effect run to the loop point', () {
      final map = TransitionTimelineMap.fromClips([
        clip('a', duration: ms(5500)),
      ]);

      expect(
        mapped(const [VideoEffect.negativeFlash()], map),
        const [VideoEffect.negativeFlash()],
      );
    });

    group('on the beat', () {
      EditorVideoEffect onBeat(
        VideoEffectType type, {
        Duration? start,
        Duration? end,
      }) => EditorVideoEffect(
        id: type.name,
        effect: VideoEffect(type: type, startTime: start, endTime: end),
        onBeat: true,
      );

      test('fires on the beats in its window', () {
        final onOutput = videoEffectsOnOutput(
          [onBeat(.zoomPulse, start: ms(1000), end: ms(3000))],
          plain,
          beats: [ms(500), ms(1500), ms(2500), ms(3500)],
        );

        expect(onOutput.single.startTime, ms(1000));
        expect(onOutput.single.endTime, ms(3000));
        expect(onOutput.single.triggers, [ms(1500), ms(2500)]);
      });

      test('is left out without a beat in its window, and keeps its start '
          'otherwise', () {
        expect(
          videoEffectsOnOutput([onBeat(.zoomPulse)], plain),
          isEmpty,
        );
        expect(
          videoEffectsOnOutput(
            [onBeat(.strobe, start: ms(1300))],
            plain,
            beats: [ms(1400)],
          ).single.startTime,
          ms(1300),
        );
      });

      test('fires a flashing effect on every beat, however close together '
          'the beats are', () {
        // 200 bpm: a beat every 300 ms, more than three a second.
        final beats = [for (var t = 0; t < 6000; t += 300) ms(t)];

        final onOutput = videoEffectsOnOutput(
          [onBeat(.strobe)],
          plain,
          beats: beats,
        );

        expect(onOutput.single.triggers, beats);
      });

      test('keeps every beat of a flashing effect on the beat across the '
          'loop point', () {
        final map = TransitionTimelineMap.fromClips([
          clip('a', duration: ms(5500)),
        ]);
        // As the video loops at 5.5 s, these flash four times within one
        // second.
        final beats = [ms(100), ms(300), ms(5200), ms(5400)];

        final onOutput = videoEffectsOnOutput(
          [onBeat(.strobe)],
          map,
          beats: beats,
        );

        expect(onOutput.single.endTime, isNull);
        expect(onOutput.single.triggers, beats);
      });

      test('gives a negative flash its default hold, not a saved length', () {
        const authored = VideoEffect.negativeFlash(
          params: {VideoEffectParams.length: 2.5},
        );

        final onBeatOutput = videoEffectsOnOutput(
          [
            const EditorVideoEffect(
              id: 'negative',
              effect: authored,
              onBeat: true,
            ),
          ],
          plain,
          beats: [ms(500), ms(1500)],
        );
        final continuousOutput = videoEffectsOnOutput([
          const EditorVideoEffect(id: 'negative', effect: authored),
        ], plain);

        expect(
          onBeatOutput.single.params,
          isNot(contains(VideoEffectParams.length)),
        );
        expect(
          continuousOutput.single.params,
          containsPair(VideoEffectParams.length, 2.5),
        );
      });
    });

    group('customVideoEffectsOnOutput', () {
      const echo = CustomVideoEffect(
        id: echoVideoEffectId,
        params: {EditorVideoEffect.intensityParam: 0.6},
        startTime: Duration(seconds: 1),
        endTime: Duration(seconds: 4),
      );

      test('moves the window onto the shorter exported video', () {
        expect(customVideoEffectsOnOutput(const [echo], compressed), [
          CustomVideoEffect(
            id: echoVideoEffectId,
            params: echo.params,
            startTime: ms(1000),
            endTime: ms(3600),
          ),
        ]);
      });

      test('leaves the window alone when no transition shortens the '
          'video', () {
        expect(customVideoEffectsOnOutput(const [echo], plain), const [echo]);
      });

      test('keeps an end that reaches the end of the video open', () {
        const untilTheEnd = CustomVideoEffect(
          id: echoVideoEffectId,
          startTime: Duration(seconds: 1),
        );

        final onOutput = customVideoEffectsOnOutput(const [
          untilTheEnd,
        ], compressed);

        expect(onOutput.single.startTime, ms(1000));
        expect(onOutput.single.endTime, isNull);
      });

      group('on the beat', () {
        final zoomBlur = EditorVideoEffect.of(
          id: 'zoom',
          type: EditorEffectType.zoomBlur,
          intensity: 0.8,
          startTime: const Duration(seconds: 1),
          endTime: const Duration(seconds: 4),
          onBeat: true,
        ).custom!;

        test('fires on the beats in its window, counted from its start on '
            'the exported video', () {
          final onOutput = customVideoEffectsOnOutput(
            [zoomBlur],
            compressed,
            beats: [ms(3000), ms(500), ms(1500), ms(3600), ms(4000)],
          );

          expect(onOutput.single.startTime, ms(1000));
          expect(onOutput.single.endTime, ms(3600));
          expect(onOutput.single.params, {
            ...zoomBlur.params,
            EditorVideoEffect.beatsParam: [500000, 2000000],
          });
        });

        test('is left out without a beat in its window', () {
          expect(
            customVideoEffectsOnOutput(
              [zoomBlur, echo],
              compressed,
              beats: [ms(500), ms(4000)],
            ).map((effect) => effect.id),
            [echoVideoEffectId],
          );
        });

        test('leaves an effect that plays all through without beats', () {
          expect(
            customVideoEffectsOnOutput(const [echo], plain, beats: [ms(2000)]),
            const [echo],
          );
        });

        test('counts the beats on the player when one maps the timeline', () {
          Duration slowed(Duration editorTime) => editorTime * 2;

          final params = customVideoEffectRenderParams(
            zoomBlur,
            plain,
            [ms(2000)],
            toPlayer: slowed,
          );

          expect(params?[EditorVideoEffect.beatsParam], [2000000]);
        });

        test('hits every beat with disco, laser, shattered glass, the speed '
            'lines, the zoom blur and the bass hits', () {
          final beats = [ms(1150), ms(1000), ms(1300), ms(1450), ms(1650)];
          const sorted = [1000000, 1150000, 1300000, 1450000, 1650000];
          CustomVideoEffect onBeat(EditorEffectType type) =>
              EditorVideoEffect.of(
                id: type.name,
                type: type,
                intensity: 0.8,
                onBeat: true,
              ).custom!;

          for (final type in [
            EditorEffectType.disco,
            EditorEffectType.laser,
            EditorEffectType.shatteredGlass,
            EditorEffectType.speedLines,
            EditorEffectType.zoomBlur,
          ]) {
            expect(
              customVideoEffectRenderParams(
                onBeat(type),
                plain,
                beats,
              )?[EditorVideoEffect.beatsParam],
              sorted,
              reason: type.name,
            );
          }
          for (final type in [
            EditorEffectType.shockwave,
            EditorEffectType.subwoofer,
          ]) {
            expect(
              customVideoEffectRenderParams(
                onBeat(type),
                plain,
                beats,
              )?[EditorVideoEffect.strikesParam],
              sorted,
              reason: type.name,
            );
          }
        });

        test('keeps heartbeat strikes at least 200 ms apart on the output and '
            'the preview clock', () {
          final heartbeat = EditorVideoEffect.of(
            id: 'heartbeat',
            type: EditorEffectType.heartbeat,
            intensity: 1,
            onBeat: true,
          ).custom!;
          final beats = [ms(1400), ms(1000), ms(1200), ms(1100), ms(1399)];

          final output = customVideoEffectRenderParams(heartbeat, plain, beats);
          final preview = customVideoEffectRenderParams(
            heartbeat,
            plain,
            beats,
            toPlayer: (editorTime) => editorTime ~/ 2,
          );

          expect(output?[EditorVideoEffect.strikesParam], [
            1000000,
            1200000,
            1400000,
          ]);
          expect(preview?[EditorVideoEffect.strikesParam], [500000, 700000]);
        });

        test('keeps the launches of the fireworks a quarter second apart, so '
            'the shader has room for every rocket', () {
          final fireworks = EditorVideoEffect.of(
            id: 'fireworks',
            type: EditorEffectType.fireworks,
            intensity: 0.8,
            onBeat: true,
          ).custom!;

          expect(
            customVideoEffectRenderParams(fireworks, plain, [
              ms(1150),
              ms(1000),
              ms(1300),
              ms(1450),
              ms(1650),
            ])?[EditorVideoEffect.beatsParam],
            [1000000, 1300000, 1650000],
          );
        });

        test('keeps the shots of the confetti cannon two seconds apart, and '
            'tells it when its window ends', () {
          final cannon = EditorVideoEffect.of(
            id: 'cannon',
            type: EditorEffectType.confettiCannon,
            intensity: 0.8,
            startTime: ms(500),
            endTime: ms(4500),
            onBeat: true,
          ).custom!;

          expect(
            customVideoEffectRenderParams(cannon, plain, [
              ms(3500),
              ms(1000),
              ms(2900),
              ms(3000),
              ms(300),
            ]),
            {
              EditorVideoEffect.intensityParam: 0.8,
              EditorVideoEffect.onBeatParam: true,
              EditorVideoEffect.beatsParam: [500000, 2500000],
              EditorVideoEffect.durationParam: 4000000,
            },
          );
        });

        test('keeps a launch of the fireworks exactly a quarter second after '
            'the last one', () {
          final fireworks = EditorVideoEffect.of(
            id: 'fireworks',
            type: EditorEffectType.fireworks,
            intensity: 0.8,
            onBeat: true,
          ).custom!;

          expect(
            customVideoEffectRenderParams(fireworks, plain, [
              ms(1000),
              ms(1250),
            ])?[EditorVideoEffect.beatsParam],
            [1000000, 1250000],
          );
        });
      });
    });

    group('flashStrikesOnOutput', () {
      CustomVideoEffect lightning({
        Duration? start,
        Duration? end,
        bool onBeat = false,
      }) => EditorVideoEffect.of(
        id: 'lightning',
        type: EditorEffectType.lightning,
        intensity: 0.7,
        startTime: start,
        endTime: end,
        onBeat: onBeat,
      ).custom!;

      test('strikes at irregular intervals all through its window', () {
        final effect = lightning();

        expect(flashStrikesOnOutput(effect, plain), [
          ms(300),
          ms(1700),
          ms(2500),
          ms(4600),
          ms(5700),
        ]);
      });

      test('counts its strikes from the start of its window on the shorter '
          'exported video', () {
        final effect = lightning(
          start: const Duration(seconds: 1),
          end: const Duration(seconds: 4),
        );

        expect(flashStrikesOnOutput(effect, compressed), [
          ms(1300),
          ms(2700),
          ms(3500),
        ]);
      });

      test('strikes on every beat in its window, however close together', () {
        final effect = lightning(onBeat: true);

        expect(
          flashStrikesOnOutput(
            effect,
            plain,
            beats: [ms(2000), ms(1000), ms(1200), ms(1500), ms(6500)],
          ),
          [ms(1000), ms(1200), ms(1500), ms(2000)],
        );
      });

      test('hands the renderer its strikes, counted from the start of its '
          'window, and a bolt for each', () {
        final effect = lightning(
          start: const Duration(seconds: 1),
          end: const Duration(seconds: 4),
        );

        final params = customVideoEffectRenderParams(effect, plain, const []);

        expect(params?[EditorVideoEffect.strikesParam], [
          300000,
          1700000,
          2500000,
        ]);
        expect(params?[EditorVideoEffect.boltsParam], [
          ...lightningBolt(0),
          ...lightningBolt(1),
          ...lightningBolt(2),
        ]);
        expect(params, isNot(contains(EditorVideoEffect.beatsParam)));
      });

      test('counts its strikes on the player when one maps the timeline', () {
        Duration slowed(Duration editorTime) => editorTime * 2;

        final params = customVideoEffectRenderParams(
          lightning(start: ms(1000)),
          plain,
          const [],
          toPlayer: slowed,
        );

        expect(
          (params?[EditorVideoEffect.strikesParam] as List?)?.first,
          600000,
        );
      });

      test('strikes a blast at the start of its window and then every '
          '0.8 s, or on every beat', () {
        final plasma = EditorVideoEffect.of(
          id: 'plasma',
          type: EditorEffectType.plasma,
          intensity: 0.7,
          startTime: ms(1000),
          endTime: ms(4000),
        ).custom!;
        final onBeat = EditorVideoEffect.of(
          id: 'smoke',
          type: EditorEffectType.smokeBurst,
          intensity: 0.7,
          onBeat: true,
        ).custom!;

        final beats = [ms(4500), ms(4700), ms(4900), ms(5300)];

        expect(flashStrikesOnOutput(plasma, plain, beats: beats), [
          ms(1000),
          ms(1800),
          ms(2600),
          ms(3400),
        ]);
        expect(flashStrikesOnOutput(onBeat, plain, beats: beats), beats);
      });

      test('hands the renderer the strikes of a blast, without bolts', () {
        final effect = EditorVideoEffect.of(
          id: 'energy',
          type: EditorEffectType.energyWave,
          intensity: 0.7,
          startTime: ms(1000),
          endTime: ms(2000),
        ).custom!;

        final params = customVideoEffectRenderParams(effect, plain, const []);

        expect(params?[EditorVideoEffect.strikesParam], [0, 800000]);
        expect(params, isNot(contains(EditorVideoEffect.boltsParam)));
      });

      test('hits a bass hit at the start of its window and then every '
          'interval, or once, with its length for the renderer', () {
        CustomVideoEffect shockwave(Map<String, Object> settings) =>
            EditorVideoEffect.of(
              id: 'shockwave',
              type: EditorEffectType.shockwave,
              intensity: 0.7,
              startTime: ms(1000),
              endTime: ms(3000),
              settings: settings,
            ).custom!;

        final repeating = customVideoEffectRenderParams(
          shockwave(
            const HitTimingSettings(
              duration: Duration(milliseconds: 1200),
              interval: Duration(milliseconds: 700),
            ).toParams(),
          ),
          plain,
          const [],
        );
        final once = customVideoEffectRenderParams(
          shockwave(
            const HitTimingSettings(
              duration: Duration(milliseconds: 500),
              interval: Duration(milliseconds: 500),
              repeats: false,
            ).toParams(),
          ),
          plain,
          const [],
        );
        final defaults = customVideoEffectRenderParams(
          shockwave(const {}),
          plain,
          const [],
        );

        expect(repeating?[EditorVideoEffect.strikesParam], [
          0,
          700000,
          1400000,
        ]);
        expect(repeating?[HitTimingSettings.hitParam], 1200000);
        expect(once?[EditorVideoEffect.strikesParam], [0]);
        expect(defaults?[EditorVideoEffect.strikesParam], [
          0,
          500000,
          1000000,
          1500000,
        ]);
        expect(defaults?[HitTimingSettings.hitParam], 500000);
      });

      test('beats the heartbeat at the start of its window and then every '
          '0.7 s by default, about 86 beats a minute, with its length for '
          'the renderer', () {
        CustomVideoEffect heartbeat(Map<String, Object> settings) =>
            EditorVideoEffect.of(
              id: 'heartbeat',
              type: EditorEffectType.heartbeat,
              intensity: 0.7,
              startTime: ms(1000),
              endTime: ms(3000),
              settings: settings,
            ).custom!;

        final defaults = customVideoEffectRenderParams(
          heartbeat(const {}),
          plain,
          const [],
        );
        final once = customVideoEffectRenderParams(
          heartbeat(
            const HitTimingSettings(
              duration: Duration(milliseconds: 900),
              interval: Duration(milliseconds: 700),
              repeats: false,
            ).toParams(),
          ),
          plain,
          const [],
        );

        expect(defaults?[EditorVideoEffect.strikesParam], [
          0,
          700000,
          1400000,
        ]);
        expect(defaults?[HitTimingSettings.hitParam], 700000);
        expect(once?[EditorVideoEffect.strikesParam], [0]);
        expect(once?[HitTimingSettings.hitParam], 900000);
      });

      test('strikes a blast that does not repeat once, at the start of its '
          'window, with its length for the renderer', () {
        final effect = EditorVideoEffect.of(
          id: 'plasma',
          type: EditorEffectType.plasma,
          intensity: 0.7,
          startTime: ms(2000),
          endTime: ms(5000),
          settings: const HitTimingSettings(
            duration: Duration(seconds: 2),
            interval: Duration(milliseconds: 800),
            repeats: false,
          ).toParams(),
        ).custom!;

        final params = customVideoEffectRenderParams(effect, plain, const []);

        expect(params?[EditorVideoEffect.strikesParam], [0]);
        expect(params?[HitTimingSettings.hitParam], 2000000);
      });

      group('police lights', () {
        CustomVideoEffect police({
          Duration? start,
          Duration? end,
          bool onBeat = false,
        }) => EditorVideoEffect.of(
          id: 'police',
          type: EditorEffectType.policeLights,
          intensity: 0.7,
          startTime: start,
          endTime: end,
          onBeat: onBeat,
        ).custom!;

        test('strike at the start of their window and then every half '
            'second', () {
          final effect = police(start: ms(1000), end: ms(3200));

          expect(flashStrikesOnOutput(effect, plain), [
            ms(1000),
            ms(1500),
            ms(2000),
            ms(2500),
            ms(3000),
          ]);
        });

        test('strike on every beat in their window', () {
          final effect = police(onBeat: true);
          final beats = [ms(500), ms(700), ms(1000), ms(1400), ms(1600)];

          expect(flashStrikesOnOutput(effect, plain, beats: beats), beats);
        });

        test('hand the renderer their strikes, without bolts', () {
          final params = customVideoEffectRenderParams(
            police(start: ms(1000), end: ms(2200)),
            plain,
            const [],
          );

          expect(params?[EditorVideoEffect.strikesParam], [
            0,
            500000,
            1000000,
          ]);
          expect(params, isNot(contains(EditorVideoEffect.boltsParam)));
        });
      });

      test('is left out without a strike in its window', () {
        expect(
          customVideoEffectsOnOutput(
            [
              lightning(start: ms(1000), end: ms(1200)),
              lightning(onBeat: true),
            ],
            plain,
            beats: [ms(7000)],
          ),
          isEmpty,
        );
      });
    });

    group('lightningBolt', () {
      test('describes each bolt within the frame, ending 55% to 85% of the '
          'way down', () {
        for (var index = 0; index < 50; index++) {
          final bolt = lightningBolt(index);

          expect(bolt, hasLength(lightningBoltValueCount));
          expect(bolt, everyElement(inInclusiveRange(0.0, 1.0)));
          expect(bolt[1], inInclusiveRange(0.15, 0.45));
          expect(bolt.last, anyOf(0.0, 1.0));
        }
      });

      test('gives each strike its own bolt, the same every time', () {
        expect(lightningBolt(3), lightningBolt(3));
        expect(lightningBolt(3), isNot(lightningBolt(4)));
      });
    });

    group('shatteredGlassCells', () {
      test('breaks the glass into 14 shards around at the default size', () {
        expect(shatteredGlassCells(1), 14);
      });

      test('breaks it into fewer, larger shards as the size grows', () {
        expect(shatteredGlassCells(0.5), 28);
        expect(shatteredGlassCells(1.5), 9);
        expect(shatteredGlassCells(2), 7);
      });

      test('keeps the count within 7 to 28 for any size', () {
        expect(shatteredGlassCells(0.1), 28);
        expect(shatteredGlassCells(10), 7);
        expect(shatteredGlassCells(0), 14);
        expect(shatteredGlassCells(double.nan), 14);
      });
    });

    group('tunnelStepDuration', () {
      test('takes 1.2 s for a copy half the size of the picture', () {
        expect(tunnelStepDuration(0.875), const Duration(milliseconds: 1200));
      });

      test('takes longer for a smaller copy, so the zoom looks equally '
          'fast', () {
        expect(tunnelStepDuration(0.2), greaterThan(tunnelStepDuration(0.9)));
      });

      test('takes half as long at twice the speed', () {
        expect(
          tunnelStepDuration(0.875, speed: 2),
          const Duration(milliseconds: 600),
        );
      });
    });

    group('tunnelPeriodUs', () {
      CustomVideoEffect tunnel({
        EditorEffectType type = EditorEffectType.tunnel,
        Duration? startTime,
        Duration? endTime,
        bool onBeat = false,
      }) => EditorVideoEffect.of(
        id: 'tunnel',
        type: type,
        intensity: 0.7,
        startTime: startTime,
        endTime: endTime,
        onBeat: onBeat,
      ).custom!;

      test('fits steps of the speed set into the window', () {
        final fast = EditorVideoEffect.of(
          id: 'tunnel',
          type: EditorEffectType.tunnel,
          intensity: 0.7,
          settings: const {EffectSettingKeys.speed: 2.0},
        ).custom!;

        // 6 s hold 8.2 steps of 0.73 s at twice the pace, so 8 of 0.75 s.
        expect(tunnelPeriodUs(fast, plain), 750000);
      });

      test('fits a whole number of steps into a tunnel over the whole '
          'video, so it zooms on across the loop', () {
        // 6 s hold 4.1 natural steps of 1.46 s, so 4 steps of 1.5 s.
        expect(tunnelPeriodUs(tunnel(), plain), 1500000);
        // 5.6 s of exported video hold 3.8, so 4 steps of 1.4 s.
        expect(tunnelPeriodUs(tunnel(), compressed), 1400000);
      });

      test('fits the steps into a window on the exported video', () {
        final period = tunnelPeriodUs(
          tunnel(startTime: ms(1000), endTime: ms(4000)),
          compressed,
        );

        // 1 s to 3.6 s on the exported video: 2 steps of 1.3 s.
        expect(period, 1300000);
      });

      test('stops counting at the loop point of a timeline longer than the '
          'export, also on a map through all clips', () {
        final long = TransitionTimelineMap.fromClips([
          clip('a', duration: ms(6800)),
        ]);

        // The export stops at 6.3 s, which holds 4.3 steps: 4 of 1.575 s.
        expect(tunnelPeriodUs(tunnel(), long), 1575000);
        expect(tunnelPeriodUs(tunnel(endTime: ms(6800)), long), 1575000);
        expect(tunnelPeriodUs(tunnel(), long.throughAllClips), 1575000);
      });

      test('keeps the natural step in a window shorter than half of it', () {
        expect(
          tunnelPeriodUs(tunnel(endTime: ms(500)), plain),
          tunnelStepDuration(0.7).inMicroseconds,
        );
      });

      test('counts the steps on the player when one maps the timeline', () {
        Duration slowed(Duration editorTime) => editorTime * 2;

        final params = customVideoEffectRenderParams(
          tunnel(),
          compressed,
          const [],
          toPlayer: slowed,
        );

        // 5.6 s of exported video hold 4 steps; on the player the window
        // runs to the 6 s editor end, doubled.
        expect(params?[EditorVideoEffect.periodParam], 3000000);
      });

      test('is what both tunnels playing all through are rendered with', () {
        for (final type in [
          EditorEffectType.tunnel,
          EditorEffectType.spiralTunnel,
        ]) {
          final rendered = customVideoEffectsOnOutput([
            tunnel(type: type),
          ], plain).single;

          expect(
            rendered.params[EditorVideoEffect.periodParam],
            1500000,
            reason: type.name,
          );
          expect(
            rendered.params[EditorVideoEffect.intensityParam],
            0.7,
            reason: type.name,
          );
        }
      });

      test('is left out of a tunnel on the beat, which steps on the '
          'beats', () {
        final rendered = customVideoEffectsOnOutput(
          [tunnel(onBeat: true)],
          plain,
          beats: [ms(2000), ms(4000)],
        ).single;

        expect(rendered.params[EditorVideoEffect.beatsParam], [
          2000000,
          4000000,
        ]);
        expect(
          rendered.params.containsKey(EditorVideoEffect.periodParam),
          isFalse,
        );
      });
    });

    group('introOutroDurationUs', () {
      CustomVideoEffect introOutro(
        EditorEffectType type, {
        Duration? startTime,
        Duration? endTime,
      }) => EditorVideoEffect.of(
        id: type.name,
        type: type,
        intensity: 1,
        startTime: startTime,
        endTime: endTime,
      ).custom!;

      test('is the length of an intro over its own window', () {
        expect(
          introOutroDurationUs(
            introOutro(
              EditorEffectType.introFade,
              startTime: Duration.zero,
              endTime: ms(1000),
            ),
            plain,
          ),
          1000000,
        );
      });

      test('runs an outro left open at its end to where the exported '
          'video loops', () {
        // 5 s on the editor timeline is 4.6 s on the exported video, which
        // ends at 5.6 s.
        expect(
          introOutroDurationUs(
            introOutro(EditorEffectType.outroCircle, startTime: ms(5000)),
            compressed,
          ),
          1000000,
        );
      });

      test('stops at the loop point of a timeline longer than the export', () {
        final long = TransitionTimelineMap.fromClips([
          clip('a', duration: ms(6800)),
        ]);

        expect(
          introOutroDurationUs(
            introOutro(
              EditorEffectType.outroCurtain,
              startTime: ms(5800),
              endTime: ms(6800),
            ),
            long,
          ),
          500000,
        );
      });

      test('closes an outro where the export stops on a map through all '
          'clips', () {
        final long = TransitionTimelineMap.fromClips([
          clip('a', duration: ms(10000)),
        ]).throughAllClips;

        expect(
          introOutroDurationUs(
            introOutro(
              EditorEffectType.outroFade,
              startTime: VideoEditorConstants.maxDuration - ms(1000),
            ),
            long,
          ),
          1000000,
        );
      });

      test('counts on the player when one maps the timeline', () {
        Duration slowed(Duration editorTime) => editorTime * 2;

        final params = customVideoEffectRenderParams(
          introOutro(
            EditorEffectType.introFocus,
            startTime: Duration.zero,
            endTime: ms(1000),
          ),
          plain,
          const [],
          toPlayer: slowed,
        );

        expect(params?[EditorVideoEffect.durationParam], 2000000);
      });

      test('is what every intro and outro is rendered with, next to its '
          'intensity', () {
        for (final type in EditorEffectType.values.where(
          (type) => type.isIntroOutro,
        )) {
          final rendered = customVideoEffectsOnOutput([
            introOutro(type, startTime: ms(2000), endTime: ms(3500)),
          ], plain).single;

          expect(rendered.params, {
            EditorVideoEffect.intensityParam: 1.0,
            EditorVideoEffect.durationParam: 1500000,
          }, reason: type.name);
        }
      });

      test('is not added to an effect that plays all through its window', () {
        final snow = EditorVideoEffect.of(
          id: 'snow',
          type: EditorEffectType.snow,
          intensity: 0.7,
        ).custom!;

        expect(customVideoEffectsOnOutput([snow], plain).single.params, {
          EditorVideoEffect.intensityParam: 0.7,
        });
      });
    });

    group('customVideoEffectsInRenderOrder', () {
      CustomVideoEffect effect(String id) => CustomVideoEffect(id: id);

      test('runs the effects that read earlier frames first and the looks '
          'last, keeping the order within each', () {
        expect(
          customVideoEffectsInRenderOrder([
            effect(silverLookId),
            effect(comicVideoEffectId),
            effect(stutterVideoEffectId),
            effect(tealOrangeLookId),
            effect(snowVideoEffectId),
            effect(echoVideoEffectId),
          ]).map((effect) => effect.id),
          [
            stutterVideoEffectId,
            echoVideoEffectId,
            comicVideoEffectId,
            snowVideoEffectId,
            silverLookId,
            tealOrangeLookId,
          ],
        );
      });

      test('runs cyberpunk, vaporwave and the rainbow cycle with the looks, '
          'after the other effects', () {
        expect(
          customVideoEffectsInRenderOrder([
            effect(rainbowCycleVideoEffectId),
            effect(cyberpunkVideoEffectId),
            effect(confettiVideoEffectId),
            effect(vaporwaveVideoEffectId),
            effect(echoVideoEffectId),
          ]).map((effect) => effect.id),
          [
            echoVideoEffectId,
            confettiVideoEffectId,
            rainbowCycleVideoEffectId,
            cyberpunkVideoEffectId,
            vaporwaveVideoEffectId,
          ],
        );
      });

      test('runs the colour splash with the looks, after the other '
          'effects', () {
        expect(
          customVideoEffectsInRenderOrder([
            effect(colorSplashVideoEffectId),
            effect(confettiVideoEffectId),
            effect(silverLookId),
            effect(echoVideoEffectId),
          ]).map((effect) => effect.id),
          [
            echoVideoEffectId,
            confettiVideoEffectId,
            colorSplashVideoEffectId,
            silverLookId,
          ],
        );
      });

      test('runs the datamosh with the Time effects, ahead of the other '
          'effects', () {
        expect(
          customVideoEffectsInRenderOrder([
            effect(pixelSortVideoEffectId),
            effect(snowVideoEffectId),
            effect(datamoshVideoEffectId),
          ]).map((effect) => effect.id),
          [datamoshVideoEffectId, pixelSortVideoEffectId, snowVideoEffectId],
        );
      });

      test('leaves a list already in that order as it is', () {
        final effects = [
          effect(timeWarpVideoEffectId),
          effect(snowVideoEffectId),
          effect(matteLookId),
        ];
        expect(customVideoEffectsInRenderOrder(effects), effects);
      });

      test('runs a Time effect that starts later ahead of one that ends '
          'where it starts', () {
        // On Android the time split keeps frames from 200 ms before its
        // start, inside the window of the motion only; running first, it
        // keeps them before the motion only draws on them.
        const motionOnly = CustomVideoEffect(
          id: motionOnlyVideoEffectId,
          endTime: Duration(seconds: 1),
        );
        const timeSplit = CustomVideoEffect(
          id: timeSplitVideoEffectId,
          startTime: Duration(seconds: 1),
          endTime: Duration(seconds: 2),
        );

        expect(
          customVideoEffectsInRenderOrder([motionOnly, timeSplit]),
          [timeSplit, motionOnly],
        );
      });

      test('puts every Time effect behind those that start once it ended, '
          'after one was cut out of another', () {
        final separated = withoutExclusiveOverlaps(
          [
            EditorVideoEffect.of(
              id: 'echo',
              type: EditorEffectType.echo,
              intensity: 0.5,
            ),
            EditorVideoEffect.of(
              id: 'stutter',
              type: EditorEffectType.stutter,
              intensity: 0.5,
              startTime: const Duration(seconds: 2),
              endTime: const Duration(seconds: 4),
            ),
          ],
          keepId: 'stutter',
          createId: () => 'echo-after',
        )!;

        final ordered = customVideoEffectsInRenderOrder([
          for (final effect in separated) effect.custom!,
        ]);

        expect(
          [for (final e in ordered) (e.id, e.startTime, e.endTime)],
          [
            (echoVideoEffectId, const Duration(seconds: 4), null),
            (
              stutterVideoEffectId,
              const Duration(seconds: 2),
              const Duration(seconds: 4),
            ),
            (echoVideoEffectId, Duration.zero, const Duration(seconds: 2)),
          ],
        );
        for (var i = 0; i < ordered.length; i++) {
          for (final later in ordered.skip(i + 1)) {
            expect(
              ordered[i].startTime! >= later.endTime!,
              isTrue,
              reason: '${ordered[i].startTime} before ${later.endTime}',
            );
          }
        }
      });
    });
  });

  group('EditorVideoEffect custom', () {
    const echo = EditorVideoEffect.custom(
      id: 'echo-1',
      custom: CustomVideoEffect(
        id: echoVideoEffectId,
        params: {EditorVideoEffect.intensityParam: 0.4, 'unrelated': 'kept'},
        startTime: Duration(seconds: 1),
      ),
    );

    test('reads its type, intensity and window from the custom effect', () {
      expect(echo.type, EditorEffectType.echo);
      expect(echo.intensity, 0.4);
      expect(echo.startTime, const Duration(seconds: 1));
      expect(echo.endTime, isNull);
      expect(echo.effect, isNull);
    });

    test('survives toMap and fromMap', () {
      expect(EditorVideoEffect.fromMap(echo.toMap(), fallbackId: 'x'), echo);
    });

    test('reads a saved fisheye back as the fisheye', () {
      const fisheye = EditorVideoEffect.custom(
        id: 'fisheye-1',
        custom: CustomVideoEffect(
          id: fisheyeVideoEffectId,
          params: {EditorVideoEffect.intensityParam: 0.8},
        ),
      );

      final read = EditorVideoEffect.fromMap(fisheye.toMap(), fallbackId: 'x');

      expect(read, fisheye);
      expect(read.type, EditorEffectType.fisheye);
      expect(read.intensity, 0.8);
    });

    test('reads saved drops back as the drops, settings included', () {
      final drops = EditorVideoEffect.of(
        id: 'drops-1',
        type: EditorEffectType.drops,
        intensity: 0.8,
        settings: const {'count': 4, 'seed': 7},
      );

      final read = EditorVideoEffect.fromMap(drops.toMap(), fallbackId: 'x');

      expect(read, drops);
      expect(read.type, EditorEffectType.drops);
      expect(read.intensity, 0.8);
      expect(read.custom!.params, {
        'count': 4,
        'seed': 7,
        EditorVideoEffect.intensityParam: 0.8,
      });
    });

    test('keeps its intensity over a setting of the same name', () {
      final drops = EditorVideoEffect.of(
        id: 'drops-1',
        type: EditorEffectType.drops,
        intensity: 0.3,
        settings: const {EditorVideoEffect.intensityParam: 1},
      );

      expect(drops.intensity, 0.3);
    });

    test('rejects a custom effect this build does not know', () {
      final map = {
        EditorVideoEffect.idKey: 'a',
        EditorVideoEffect.customKey: const CustomVideoEffect(
          id: 'someone.else',
        ).toMap(),
      };
      expect(
        () => EditorVideoEffect.fromMap(map, fallbackId: 'x'),
        throwsArgumentError,
      );
    });

    test('keeps its params when retimed', () {
      final moved = echo.retimed(
        startTime: const Duration(seconds: 2),
        endTime: const Duration(seconds: 3),
      );
      expect(moved.custom!.params, echo.custom!.params);
      expect(moved.startTime, const Duration(seconds: 2));
      expect(moved.endTime, const Duration(seconds: 3));
    });

    test('reads every custom type back as itself', () {
      final custom = [
        for (final type in EditorEffectType.values)
          if (type.customId != null) type,
      ];
      expect(custom, hasLength(199));
      for (final type in custom) {
        final effect = EditorVideoEffect.of(
          id: 'x',
          type: type,
          intensity: 0.5,
        );
        expect(
          EditorVideoEffect.fromMap(effect.toMap(), fallbackId: 'y').type,
          type,
        );
      }
    });

    test('only the zoom blur, the spin blur, the speed lines, the shockwave, '
        'the subwoofer, the heartbeat, the blasts, the time split, the '
        'stutter, the tunnels, shattered glass, disco, laser, lightning, the '
        'police lights, the fireworks and the confetti cannon of the custom effects '
        'fire on the beat', () {
      for (final type in [
        EditorEffectType.zoomBlur,
        EditorEffectType.speedLines,
        EditorEffectType.shockwave,
        EditorEffectType.subwoofer,
        EditorEffectType.heartbeat,
        EditorEffectType.plasma,
        EditorEffectType.energyWave,
        EditorEffectType.smokeBurst,
        EditorEffectType.timeSplit,
        EditorEffectType.stutter,
        EditorEffectType.tunnel,
        EditorEffectType.spiralTunnel,
        EditorEffectType.shatteredGlass,
        EditorEffectType.disco,
        EditorEffectType.laser,
        EditorEffectType.lightning,
        EditorEffectType.policeLights,
        EditorEffectType.fireworks,
        EditorEffectType.confettiCannon,
      ]) {
        expect(type.supportsOnBeat, isTrue, reason: type.name);
      }
      final spinBlur = EditorVideoEffect.of(
        id: 'spin',
        type: EditorEffectType.spinBlur,
        intensity: 0.5,
        onBeat: true,
      );
      expect(spinBlur.onBeat, isTrue);
      expect(spinBlur.custom!.params[EditorVideoEffect.onBeatParam], isTrue);
      for (final type in [
        EditorEffectType.echo,
        EditorEffectType.longExposure,
        EditorEffectType.motionOnly,
        EditorEffectType.timeWarp,
        EditorEffectType.cloneTrail,
        EditorEffectType.tapeRewind,
        EditorEffectType.drops,
        EditorEffectType.pinch,
        EditorEffectType.heatHaze,
        EditorEffectType.handheldSway,
        EditorEffectType.lightLeak,
        EditorEffectType.lensFlare,
        EditorEffectType.confetti,
        EditorEffectType.fog,
        EditorEffectType.butterflies,
        EditorEffectType.emojiRain,
        EditorEffectType.comic,
      ]) {
        expect(type.supportsOnBeat, isFalse, reason: type.name);
        expect(
          EditorVideoEffect.of(
            id: 'x',
            type: type,
            intensity: 0.5,
            onBeat: true,
          ).onBeat,
          isFalse,
          reason: type.name,
        );
      }
    });

    test('keeps onBeat in its params, through toMap, fromMap and a move', () {
      final zoomBlur = EditorVideoEffect.of(
        id: 'zoom',
        type: EditorEffectType.zoomBlur,
        intensity: 0.5,
        onBeat: true,
      );

      expect(zoomBlur.custom!.params[EditorVideoEffect.onBeatParam], isTrue);
      final read = EditorVideoEffect.fromMap(zoomBlur.toMap(), fallbackId: 'x');
      expect(read, zoomBlur);
      expect(read.onBeat, isTrue);
      expect(
        read
            .retimed(
              startTime: const Duration(seconds: 1),
              endTime: const Duration(seconds: 2),
            )
            .onBeat,
        isTrue,
      );
      expect(
        EditorVideoEffect.of(
          id: 'zoom',
          type: EditorEffectType.zoomBlur,
          intensity: 0.5,
        ).custom!.params,
        isNot(contains(EditorVideoEffect.onBeatParam)),
      );
    });

    test('counts lightning as flashing, but not disco, laser, shattered '
        'glass or the speed lines', () {
      expect(EditorEffectType.lightning.isFlashing, isTrue);
      expect(EditorEffectType.disco.isFlashing, isFalse);
      expect(EditorEffectType.laser.isFlashing, isFalse);
      expect(EditorEffectType.shatteredGlass.isFlashing, isFalse);
      expect(EditorEffectType.shatteredGlass.exclusiveGroup, isNull);
      expect(EditorEffectType.speedLines.isFlashing, isFalse);
      expect(EditorEffectType.speedLines.exclusiveGroup, isNull);
    });

    test('counts the police lights as flashing, but not the lens flare', () {
      expect(EditorEffectType.policeLights.isFlashing, isTrue);
      expect(EditorEffectType.lensFlare.isFlashing, isFalse);
      expect(EditorEffectType.lensFlare.exclusiveGroup, isNull);
    });

    test('counts the blasts as flashing, but not the shockwave or the '
        'subwoofer', () {
      for (final type in [
        EditorEffectType.plasma,
        EditorEffectType.energyWave,
        EditorEffectType.smokeBurst,
      ]) {
        expect(type.isFlashing, isTrue, reason: type.name);
      }
      expect(EditorEffectType.shockwave.isFlashing, isFalse);
      expect(EditorEffectType.subwoofer.isFlashing, isFalse);
    });

    test('does not require an effect-based flashing label for heartbeat', () {
      expect(EditorEffectType.heartbeat.isFlashing, isFalse);
      expect(isFlashingCustomVideoEffect(heartbeatVideoEffectId), isFalse);
    });

    test('does not count the slow zoom as flashing or firing on the beat', () {
      expect(EditorEffectType.slowZoom.isFlashing, isFalse);
      expect(isFlashingCustomVideoEffect(slowZoomVideoEffectId), isFalse);
      expect(EditorEffectType.slowZoom.supportsOnBeat, isFalse);
    });

    test('never counts as flashing', () {
      expect(EditorEffectType.echo.isFlashing, isFalse);
      expect(
        withoutExclusiveOverlaps(
          [echo],
          keepId: 'echo-1',
          createId: () => 'new',
        ),
        isNull,
      );
    });
  });

  group(EditorEffectCategory, () {
    test('lists every type the picker offers under exactly one category, and '
        'leaves no category empty', () {
      expect(
        [for (final category in EditorEffectCategory.values) ...category.types],
        unorderedEquals(EditorEffectType.values),
      );
      for (final category in EditorEffectCategory.values) {
        expect(category.types, isNotEmpty, reason: category.name);
      }
    });

    test('lists the echo and the other effects built on earlier frames '
        'under time, and only those, the datamosh and the burning '
        'motion read earlier frames', () {
      expect(EditorEffectCategory.time.types, [
        EditorEffectType.echo,
        EditorEffectType.timeSplit,
        EditorEffectType.timeMirror,
        EditorEffectType.lenticular,
        EditorEffectType.longExposure,
        EditorEffectType.motionOnly,
        EditorEffectType.stutter,
        EditorEffectType.timeWarp,
        EditorEffectType.cloneTrail,
        EditorEffectType.tapeRewind,
        EditorEffectType.zoetrope,
      ]);
      expect(
        [
          for (final type in EditorEffectType.values)
            if (type.readsEarlierFrames) type,
        ],
        unorderedEquals([
          ...EditorEffectCategory.time.types,
          EditorEffectType.datamosh,
          EditorEffectType.burningMotion,
        ]),
      );
      expect(
        EditorEffectCategory.values.indexOf(EditorEffectCategory.time),
        EditorEffectCategory.values.indexOf(EditorEffectCategory.motion) + 1,
      );
    });

    test('lists the datamosh, the pixel sort, deep fried, the pixel stretch, '
        'the broken screen and the pixel dust under glitch, after the built-in '
        'glitches', () {
      expect(EditorEffectCategory.glitch.types, [
        const EditorEffectType.builtIn(VideoEffectType.glitch),
        const EditorEffectType.builtIn(VideoEffectType.rgbSplit),
        const EditorEffectType.builtIn(VideoEffectType.pixelate),
        const EditorEffectType.builtIn(VideoEffectType.pixelPulse),
        const EditorEffectType.builtIn(VideoEffectType.blockGlitch),
        EditorEffectType.datamosh,
        EditorEffectType.pixelSort,
        EditorEffectType.deepFried,
        EditorEffectType.pixelStretch,
        EditorEffectType.brokenScreen,
        EditorEffectType.pixelDust,
      ]);
    });

    test('lists the handheld sway, the 3D tilt, the cube, the burning '
        'motion, the zoom blur, the spin blur, '
        'the speed lines, the bass hits, the heartbeat, the slow zoom, the '
        'endless zoom and the blasts '
        'under motion, after the shake and the zoom pulse', () {
      expect(EditorEffectCategory.motion.types, [
        const EditorEffectType.builtIn(VideoEffectType.shake),
        const EditorEffectType.builtIn(VideoEffectType.zoomPulse),
        EditorEffectType.handheldSway,
        EditorEffectType.tilt3d,
        EditorEffectType.videoCube,
        EditorEffectType.burningMotion,
        EditorEffectType.zoomBlur,
        EditorEffectType.spinBlur,
        EditorEffectType.speedLines,
        EditorEffectType.shockwave,
        EditorEffectType.subwoofer,
        EditorEffectType.heartbeat,
        EditorEffectType.slowZoom,
        EditorEffectType.endlessZoom,
        EditorEffectType.plasma,
        EditorEffectType.energyWave,
        EditorEffectType.smokeBurst,
      ]);
    });

    test('lists the pinch after the fisheye, and the swirl, ripple, fluted '
        'glass, frosted glass, the tunnels, heat haze, shattered glass, the '
        'tiny planet, underwater, the black hole, the insect eye, the mirrors '
        'and the frost under distort, after the tilt-shift', () {
      expect(EditorEffectCategory.distort.types, [
        const EditorEffectType.builtIn(VideoEffectType.mirror),
        const EditorEffectType.builtIn(VideoEffectType.kaleidoscope),
        const EditorEffectType.builtIn(VideoEffectType.splitScreen),
        const EditorEffectType.builtIn(VideoEffectType.wave),
        EditorEffectType.fisheye,
        EditorEffectType.pinch,
        EditorEffectType.drops,
        EditorEffectType.tiltShift,
        EditorEffectType.swirl,
        EditorEffectType.ripple,
        EditorEffectType.flutedGlass,
        EditorEffectType.frostedGlass,
        EditorEffectType.tunnel,
        EditorEffectType.spiralTunnel,
        EditorEffectType.heatHaze,
        EditorEffectType.shatteredGlass,
        EditorEffectType.tinyPlanet,
        EditorEffectType.underwater,
        EditorEffectType.blackHole,
        EditorEffectType.insectEye,
        EditorEffectType.funhouseMirror,
        EditorEffectType.mirrorLake,
        EditorEffectType.frost,
      ]);
    });

    test('lists the light rays, anamorphic, prism, window light, spotlight, '
        'disco, laser, lightning, lens flare, star glint, heart bokeh, neon '
        'frame, the sparkler, passing car, the day and night, police lights, '
        'aurora, firelight and black light under light, after the light '
        'leak', () {
      expect(EditorEffectCategory.light.types, [
        const EditorEffectType.builtIn(VideoEffectType.strobe),
        const EditorEffectType.builtIn(VideoEffectType.negativeFlash),
        const EditorEffectType.builtIn(VideoEffectType.vignette),
        const EditorEffectType.builtIn(VideoEffectType.glow),
        EditorEffectType.lightLeak,
        EditorEffectType.lightRays,
        EditorEffectType.anamorphic,
        EditorEffectType.prism,
        EditorEffectType.windowLight,
        EditorEffectType.spotlight,
        EditorEffectType.disco,
        EditorEffectType.laser,
        EditorEffectType.lightning,
        EditorEffectType.lensFlare,
        EditorEffectType.starGlint,
        EditorEffectType.heartBokeh,
        EditorEffectType.neonFrame,
        EditorEffectType.sparkler,
        EditorEffectType.passingCar,
        EditorEffectType.dayNight,
        EditorEffectType.policeLights,
        EditorEffectType.aurora,
        EditorEffectType.firelight,
        EditorEffectType.blackLight,
      ]);
    });

    test('lists every colour-graded look under looks, each with its own '
        'table, and the colour splash, cyberpunk, vaporwave and the rainbow '
        'cycle after them', () {
      final looks = EditorEffectCategory.looks.types;
      expect(looks, [
        EditorEffectType.tealOrange,
        EditorEffectType.warmFilm,
        EditorEffectType.slideFilm,
        EditorEffectType.coolFilm,
        EditorEffectType.matte,
        EditorEffectType.bleachBypass,
        EditorEffectType.crossProcess,
        EditorEffectType.goldenHour,
        EditorEffectType.moonlight,
        EditorEffectType.silver,
        EditorEffectType.infrared,
        EditorEffectType.horror,
        EditorEffectType.colorSplash,
        EditorEffectType.cyberpunk,
        EditorEffectType.vaporwave,
        EditorEffectType.rainbowCycle,
      ]);
      final graded = looks.take(12);
      expect(
        lookTableAssets.keys,
        unorderedEquals(graded.map((type) => type.customId)),
      );
      expect(lookTableAssets.values.toSet(), hasLength(graded.length));
      expect(EditorEffectType.colorSplash.canFade, isTrue);
      for (final type in looks) {
        expect(type.supportsOnBeat, isFalse, reason: type.name);
        expect(type.isFlashing, isFalse, reason: type.name);
      }
    });

    test("ships each look's table as the 1089x33 strip the renderers "
        'read', () {
      for (final asset in lookTableAssets.values) {
        final bytes = File(asset).readAsBytesSync();
        // The PNG's IHDR: width and height, 8-bit RGB.
        final header = ByteData.sublistView(bytes, 16, 26);
        expect(header.getUint32(0), 33 * 33, reason: asset);
        expect(header.getUint32(4), 33, reason: asset);
        expect(header.getUint8(8), 8, reason: asset);
        expect(header.getUint8(9), 2, reason: asset);
      }
    });

    test('lists the tape, film, screen, game, 3D, home video, webcam, instant '
        'photo and security camera looks under retro, the ones Divine draws '
        'after the built-in ones', () {
      expect(EditorEffectCategory.retro.types, [
        const EditorEffectType.builtIn(VideoEffectType.vhs),
        const EditorEffectType.builtIn(VideoEffectType.tvStatic),
        const EditorEffectType.builtIn(VideoEffectType.oldFilm),
        const EditorEffectType.builtIn(VideoEffectType.filmGrain),
        const EditorEffectType.builtIn(VideoEffectType.signalInterference),
        const EditorEffectType.builtIn(VideoEffectType.crt),
        EditorEffectType.eightBit,
        EditorEffectType.anaglyph,
        EditorEffectType.camcorder,
        EditorEffectType.webcam,
        EditorEffectType.frozenWindow,
        EditorEffectType.robotVision,
        EditorEffectType.vinyl,
        EditorEffectType.instantPhoto,
        EditorEffectType.handheld,
        EditorEffectType.filmBurn,
        EditorEffectType.ledWall,
        EditorEffectType.cctv,
      ]);
    });

    test('lists the falling, floating and bursting particles under particles, '
        'from the ones that fall to the ones that glow', () {
      expect(EditorEffectCategory.particles.types, [
        EditorEffectType.snow,
        EditorEffectType.snowCover,
        EditorEffectType.rain,
        EditorEffectType.sandstorm,
        EditorEffectType.fog,
        EditorEffectType.leaves,
        EditorEffectType.blossoms,
        EditorEffectType.fourSeasons,
        EditorEffectType.dandelions,
        EditorEffectType.butterflies,
        EditorEffectType.bats,
        EditorEffectType.ghosts,
        EditorEffectType.starFlight,
        EditorEffectType.paperPlanes,
        EditorEffectType.confetti,
        EditorEffectType.confettiCannon,
        EditorEffectType.streamers,
        EditorEffectType.colorPowder,
        EditorEffectType.emojiRain,
        EditorEffectType.photoRain,
        EditorEffectType.money,
        EditorEffectType.stars,
        EditorEffectType.balloons,
        EditorEffectType.hearts,
        EditorEffectType.bubbles,
        EditorEffectType.notes,
        EditorEffectType.sparkles,
        EditorEffectType.fireworks,
        EditorEffectType.shootingStars,
        EditorEffectType.bokeh,
        EditorEffectType.fireflies,
        EditorEffectType.flames,
        EditorEffectType.embers,
      ]);
    });

    test('lets the flames flicker and the shooting stars streak by without '
        'counting as flashing, all through their window', () {
      for (final type in [
        EditorEffectType.flames,
        EditorEffectType.shootingStars,
      ]) {
        expect(
          type.category,
          EditorEffectCategory.particles,
          reason: type.name,
        );
        expect(type.isFlashing, isFalse, reason: type.name);
        expect(isFlashingCustomVideoEffect(type.customId!), isFalse);
        expect(type.supportsOnBeat, isFalse, reason: type.name);
        expect(type.exclusiveGroup, isNull, reason: type.name);
        expect(
          type.placement,
          EditorEffectPlacement.wholeVideo,
          reason: type.name,
        );
      }
      expect(EditorEffectType.flames.customId, 'divine.flames');
      expect(EditorEffectType.shootingStars.customId, 'divine.shootingStars');
    });

    test('lets the paper planes glide by as particles that never count as '
        'flashing, all through their window', () {
      const type = EditorEffectType.paperPlanes;
      expect(type.customId, 'divine.paperPlanes');
      expect(type.category, EditorEffectCategory.particles);
      expect(type.isFlashing, isFalse);
      expect(isFlashingCustomVideoEffect(paperPlanesVideoEffectId), isFalse);
      expect(type.supportsOnBeat, isFalse);
      expect(type.exclusiveGroup, isNull);
      expect(type.placement, EditorEffectPlacement.wholeVideo);
    });

    test('lets the fireworks burst without counting as flashing, so they '
        'neither replace a flashing effect nor need the content warning', () {
      expect(EditorEffectType.fireworks.isFlashing, isFalse);
      expect(EditorEffectType.fireworks.exclusiveGroup, isNull);
      expect(isFlashingCustomVideoEffect(fireworksVideoEffectId), isFalse);
    });

    test('lets the firelight flicker without counting as flashing, so it '
        'needs no content warning and plays all through its window', () {
      const firelight = EditorEffectType.firelight;
      expect(firelight.customId, 'divine.firelight');
      expect(firelight.category, EditorEffectCategory.light);
      expect(firelight.isFlashing, isFalse);
      expect(
        requiredContentLabelsForEffects(
          const [],
          customEffects: const [
            CustomVideoEffect(
              id: firelightVideoEffectId,
              params: {EditorVideoEffect.intensityParam: 1.0},
            ),
          ],
        ),
        isEmpty,
      );
      expect(firelight.supportsOnBeat, isFalse);
      expect(firelight.exclusiveGroup, isNull);
      expect(firelight.placement, EditorEffectPlacement.wholeVideo);
    });

    test('holds the black light still, so it needs no content warning and '
        'plays all through its window without being timed to it', () {
      const blackLight = EditorEffectType.blackLight;
      expect(blackLight.customId, 'divine.blackLight');
      expect(blackLight.category, EditorEffectCategory.light);
      expect(blackLight.isFlashing, isFalse);
      expect(isFlashingCustomVideoEffect(blackLightVideoEffectId), isFalse);
      expect(
        requiredContentLabelsForEffects(
          const [],
          customEffects: const [
            CustomVideoEffect(
              id: blackLightVideoEffectId,
              params: {EditorVideoEffect.intensityParam: 1.0},
            ),
          ],
        ),
        isEmpty,
      );
      expect(blackLight.supportsOnBeat, isFalse);
      expect(blackLight.exclusiveGroup, isNull);
      expect(blackLight.placement, EditorEffectPlacement.wholeVideo);
    });

    test('lets the pixel stretch drift its cut line without counting as '
        'flashing, so it needs no content warning', () {
      const stretch = EditorEffectType.pixelStretch;
      expect(stretch.customId, 'divine.pixelStretch');
      expect(stretch.category, EditorEffectCategory.glitch);
      expect(stretch.isFlashing, isFalse);
      expect(
        requiredContentLabelsForEffects(
          const [],
          customEffects: const [
            CustomVideoEffect(
              id: pixelStretchVideoEffectId,
              params: {EditorVideoEffect.intensityParam: 1.0},
            ),
          ],
        ),
        isEmpty,
      );
      expect(stretch.exclusiveGroup, isNull);
      expect(stretch.placement, EditorEffectPlacement.wholeVideo);
      expect(stretch.canFade, isTrue);
    });

    test('lets the rainbow cycle turn the hues without counting as '
        'flashing, so it needs no content warning and plays all through its '
        'window', () {
      const rainbow = EditorEffectType.rainbowCycle;
      expect(rainbow.customId, 'divine.rainbowCycle');
      expect(rainbow.category, EditorEffectCategory.looks);
      expect(rainbow.isFlashing, isFalse);
      expect(isFlashingCustomVideoEffect(rainbowCycleVideoEffectId), isFalse);
      expect(
        requiredContentLabelsForEffects(
          const [],
          customEffects: const [
            CustomVideoEffect(
              id: rainbowCycleVideoEffectId,
              params: {EditorVideoEffect.intensityParam: 1.0},
            ),
          ],
        ),
        isEmpty,
      );
      expect(rainbow.supportsOnBeat, isFalse);
      expect(rainbow.exclusiveGroup, isNull);
      expect(rainbow.placement, EditorEffectPlacement.wholeVideo);
    });

    test('lets the rainbow cycle fade but not follow the sound, whose pulses '
        'on top of its turning could flash a red', () {
      const rainbow = EditorEffectType.rainbowCycle;
      expect(rainbow.canFade, isTrue);
      expect(rainbow.canFollowSound, isFalse);
      // The sound's pulses add up with the color powder's bursts, the frozen
      // window's drift, the sandstorm's gusts, the sand drawing's waves, the
      // cube's turn and the sparkler's sparks too, and the endless zoom and the
      // zoetrope, which take the place of the whole picture, would come and go
      // with every note. Every other effect that fades can still follow it.
      const steady = [
        rainbow,
        EditorEffectType.colorPowder,
        EditorEffectType.frozenWindow,
        EditorEffectType.sandstorm,
        EditorEffectType.sandDrawing,
        EditorEffectType.videoCube,
        EditorEffectType.sparkler,
        EditorEffectType.endlessZoom,
        EditorEffectType.zoetrope,
      ];
      for (final type in EditorEffectType.values) {
        if (steady.contains(type)) {
          expect(type.canFade, isTrue, reason: '$type');
          expect(type.canFollowSound, isFalse, reason: '$type');
        } else {
          expect(type.canFollowSound, type.canFade, reason: '$type');
        }
      }
      final effect = EditorVideoEffect.of(
        id: 'rainbow',
        type: rainbow,
        intensity: 1,
        soundBand: EffectSoundBand.bass,
      );
      expect(effect.soundBand, isNull);
      expect(
        effect.custom?.params,
        isNot(contains(EditorVideoEffect.soundBandParam)),
      );
    });

    test('names cyberpunk and vaporwave as the native looks register '
        'them', () {
      expect(EditorEffectType.cyberpunk.customId, 'divine.cyberpunk');
      expect(EditorEffectType.vaporwave.customId, 'divine.vaporwave');
      for (final type in [
        EditorEffectType.cyberpunk,
        EditorEffectType.vaporwave,
      ]) {
        expect(type.placement, EditorEffectPlacement.wholeVideo);
        expect(type.canFade, isTrue, reason: type.name);
        expect(lookTableAssets[type.customId], isNull, reason: type.name);
      }
    });

    test('plays the camcorder, the handheld screen, the film burn, the LED '
        'wall and the security cam all through their window, fading as the '
        'others do, without flashing', () {
      for (final type in [
        EditorEffectType.camcorder,
        EditorEffectType.handheld,
        EditorEffectType.filmBurn,
        EditorEffectType.ledWall,
        EditorEffectType.cctv,
      ]) {
        expect(type.supportsOnBeat, isFalse, reason: type.name);
        expect(type.isFlashing, isFalse, reason: type.name);
        expect(type.exclusiveGroup, isNull, reason: type.name);
        expect(type.canFade, isTrue, reason: type.name);
        expect(EditorEffectType.byName(type.name), type, reason: type.name);
      }
    });

    test('ships the date stamp glyphs as the 228x16 strip the renderers read, '
        'each character inside its outline and clear of its border', () {
      final bytes = File(dateStampGlyphsAsset).readAsBytesSync();
      // The PNG's IHDR: width and height, 8-bit RGB.
      final header = ByteData.sublistView(bytes, 16, 26);
      const width = dateStampGlyphCount * 12;
      expect(dateStampGlyphCount, 19);
      expect(header.getUint32(0), width);
      expect(header.getUint32(4), 16);
      expect(header.getUint8(8), 8);
      expect(header.getUint8(9), 2);

      final compressed = <int>[];
      for (var at = 8; at < bytes.length;) {
        final length = ByteData.sublistView(bytes, at, at + 4).getUint32(0);
        final type = String.fromCharCodes(bytes, at + 4, at + 8);
        if (type == 'IDAT') {
          compressed.addAll(bytes.sublist(at + 8, at + 8 + length));
        }
        at += 12 + length;
      }
      final rows = ZLibDecoder().convert(compressed);
      expect(rows, hasLength(16 * (1 + width * 3)));
      final ink = List<int>.filled(dateStampGlyphCount, 0);
      for (var y = 0; y < 16; y++) {
        final row = y * (1 + width * 3);
        for (var x = 0; x < width; x++) {
          final red = rows[row + 1 + x * 3];
          final green = rows[row + 1 + x * 3 + 1];
          final column = x % 12;
          final border = column == 0 || column == 11 || y == 0 || y == 15;
          expect(green, greaterThanOrEqualTo(red), reason: '($x, $y)');
          if (border) expect(red, 0, reason: '($x, $y)');
          ink[x ~/ 12] += red;
        }
      }
      for (var glyph = 0; glyph < dateStampGlyphCount; glyph++) {
        expect(
          ink[glyph],
          greaterThan(0),
          reason: dateStampGlyphCharacters[glyph],
        );
      }
    });

    test('lists the intros under intro and the outros under outro, last, '
        'each look in the same order', () {
      expect(EditorEffectCategory.values.sublist(9), [
        EditorEffectCategory.intro,
        EditorEffectCategory.outro,
      ]);
      expect(EditorEffectCategory.intro.types, [
        EditorEffectType.introFade,
        EditorEffectType.introCircle,
        EditorEffectType.introCinema,
        EditorEffectType.introCurtain,
        EditorEffectType.introFocus,
        EditorEffectType.introTv,
        EditorEffectType.introCountdown,
        EditorEffectType.introGlitch,
        EditorEffectType.introPixelate,
        EditorEffectType.introShutter,
        EditorEffectType.introBlinds,
        EditorEffectType.introEyes,
        EditorEffectType.introInk,
        EditorEffectType.introZipper,
        EditorEffectType.introBurn,
        EditorEffectType.introFog,
        EditorEffectType.introWiper,
        EditorEffectType.introScratchCard,
        EditorEffectType.introBalloons,
        EditorEffectType.introClouds,
        EditorEffectType.introPetals,
      ]);
      expect(EditorEffectCategory.outro.types, [
        EditorEffectType.outroFade,
        EditorEffectType.outroCircle,
        EditorEffectType.outroCinema,
        EditorEffectType.outroCurtain,
        EditorEffectType.outroFocus,
        EditorEffectType.outroTv,
        EditorEffectType.outroGlitch,
        EditorEffectType.outroPixelate,
        EditorEffectType.outroShutter,
        EditorEffectType.outroBlinds,
        EditorEffectType.outroEyes,
        EditorEffectType.outroInk,
        EditorEffectType.outroZipper,
        EditorEffectType.outroBurn,
        EditorEffectType.outroFog,
        EditorEffectType.outroWiper,
        EditorEffectType.outroScratchCard,
        EditorEffectType.outroBalloons,
        EditorEffectType.outroClouds,
        EditorEffectType.outroPetals,
      ]);
      expect(
        EditorEffectCategory.intro.types.map((type) => type.introOutroLook),
        IntroOutroLook.values,
      );
      expect(
        EditorEffectCategory.outro.types.map((type) => type.introOutroLook),
        IntroOutroLook.values.where((look) => look.hasOutro),
      );
      for (final category in [
        EditorEffectCategory.intro,
        EditorEffectCategory.outro,
      ]) {
        for (final type in category.types) {
          expect(type.supportsOnBeat, isFalse, reason: type.name);
          expect(type.isFlashing, isFalse, reason: type.name);
          expect(EditorEffectType.byName(type.name), type, reason: type.name);
        }
      }
    });

    test('gives every look an outro but the countdown, which counts down to '
        'the picture and lasts half a second longer', () {
      for (final look in IntroOutroLook.values) {
        final countdown = look == IntroOutroLook.countdown;
        expect(look.hasOutro, !countdown, reason: look.name);
        expect(
          look.startingDuration,
          countdown ? countdownEffectDuration : introOutroEffectDuration,
          reason: look.name,
        );
        expect(
          EditorEffectType.values.where(
            (type) =>
                type.introOutroLook == look &&
                type.placement == EditorEffectPlacement.ending,
          ),
          hasLength(countdown ? 0 : 1),
          reason: look.name,
        );
      }
    });

    test('lists the paintings, drawing, prints, crafts, neon, characters, '
        'camera views, the hologram, the emboss and the blueprint under art, '
        'right after retro', () {
      expect(EditorEffectCategory.values.indexOf(EditorEffectCategory.art), 1);
      expect(EditorEffectCategory.art.types, [
        EditorEffectType.watercolor,
        EditorEffectType.oilPaint,
        EditorEffectType.pencilSketch,
        EditorEffectType.doodleNotebook,
        EditorEffectType.chalkboard,
        EditorEffectType.sandDrawing,
        EditorEffectType.comic,
        EditorEffectType.riso,
        EditorEffectType.popArt,
        EditorEffectType.paperCut,
        EditorEffectType.crossStitch,
        EditorEffectType.knitted,
        EditorEffectType.bricks,
        EditorEffectType.emojiMosaic,
        EditorEffectType.stainedGlass,
        EditorEffectType.neonEdges,
        EditorEffectType.ascii,
        EditorEffectType.digitalRain,
        EditorEffectType.thermal,
        EditorEffectType.nightVision,
        EditorEffectType.xRay,
        EditorEffectType.hologram,
        EditorEffectType.emboss,
        EditorEffectType.blueprint,
        EditorEffectType.lineRelief,
        EditorEffectType.scratchArt,
      ]);
      for (final type in EditorEffectCategory.art.types) {
        expect(type.supportsOnBeat, isFalse, reason: type.name);
        expect(type.isFlashing, isFalse, reason: type.name);
        expect(EditorEffectType.byName(type.name), type, reason: type.name);
      }
    });

    test('ships the ASCII glyphs as the 240x24 strip the renderers read, '
        'each glyph inked more than the one before', () {
      final bytes = File(asciiGlyphsAsset).readAsBytesSync();
      // The PNG's IHDR: width and height, 8-bit RGB.
      final header = ByteData.sublistView(bytes, 16, 26);
      const width = 10 * 24;
      expect(header.getUint32(0), width);
      expect(header.getUint32(4), 24);
      expect(header.getUint8(8), 8);
      expect(header.getUint8(9), 2);

      // The generator writes every row unfiltered, so the inflated data is
      // each row's filter byte, 0, and its pixels.
      final compressed = <int>[];
      for (var at = 8; at < bytes.length;) {
        final length = ByteData.sublistView(bytes, at, at + 4).getUint32(0);
        final type = String.fromCharCodes(bytes, at + 4, at + 8);
        if (type == 'IDAT') {
          compressed.addAll(bytes.sublist(at + 8, at + 8 + length));
        }
        at += 12 + length;
      }
      final rows = ZLibDecoder().convert(compressed);
      expect(rows, hasLength(24 * (1 + width * 3)));
      final ink = List<int>.filled(10, 0);
      for (var y = 0; y < 24; y++) {
        final row = y * (1 + width * 3);
        expect(rows[row], 0, reason: 'row $y filter');
        for (var x = 0; x < width; x++) {
          ink[x ~/ 24] += rows[row + 1 + x * 3];
        }
      }
      expect(ink.first, 0);
      for (var glyph = 1; glyph < 10; glyph++) {
        expect(ink[glyph], greaterThan(ink[glyph - 1]), reason: '$glyph');
      }
    });
  });

  group('camcorderStampGlyphs', () {
    test('writes the stored day the stored way, in glyphs of the atlas', () {
      expect(
        camcorderStampGlyphs({
          EffectSettingKeys.date: 20261202,
          EffectSettingKeys.dateFormat: DateStampLayout.dayMonthYearDots.index,
        }),
        [0, 2, 10, 1, 2, 10, 2, 0, 2, 6],
      );
      expect(
        camcorderStampGlyphs({
          EffectSettingKeys.date: 20260305,
          EffectSettingKeys.dateFormat:
              DateStampLayout.yearMonthDayDashes.index,
        }),
        [2, 0, 2, 6, 12, 0, 3, 12, 0, 5],
      );
    });

    test('writes nothing while the stamp is off, or for a camcorder without '
        'a day', () {
      expect(
        camcorderStampGlyphs({
          EffectSettingKeys.date: 20261202,
          EffectSettingKeys.stamp: false,
        }),
        isEmpty,
      );
      expect(camcorderStampGlyphs(const {}), isEmpty);
      expect(
        camcorderStampGlyphs({EffectSettingKeys.date: 20260230}),
        isEmpty,
      );
    });

    test('is what the camcorder is rendered with, next to its own '
        'params', () {
      final map = TransitionTimelineMap.fromClips([
        DivineVideoClip(
          id: 'a',
          video: EditorVideo.file('${Directory.systemTemp.path}/a.mp4'),
          duration: const Duration(seconds: 3),
          recordedAt: DateTime(2026),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
        ),
      ]);
      final camcorder = EditorVideoEffect.of(
        id: 'c',
        type: EditorEffectType.camcorder,
        intensity: 0.7,
        settings: {
          EffectSettingKeys.date: 19981224,
          EffectSettingKeys.dateFormat:
              DateStampLayout.monthDayYearSlashes.index,
        },
      ).custom!;

      final rendered = customVideoEffectsOnOutput([camcorder], map).single;

      expect(rendered.params[EditorVideoEffect.stampParam], [
        1, 2, 11, 2, 4, 11, 1, 9, 9, 8, //
      ]);
      expect(rendered.params[EffectSettingKeys.date], 19981224);
      expect(rendered.params[EditorVideoEffect.intensityParam], 0.7);
    });
  });

  group('cctvTimestampParams', () {
    test('writes the stored day the stored way and starts the clock at the '
        'stored time', () {
      expect(
        cctvTimestampParams({
          EditorVideoEffect.intensityParam: 0.7,
          EffectSettingKeys.date: 20261202,
          EffectSettingKeys.dateFormat: DateStampLayout.dayMonthYearDots.index,
          EffectSettingKeys.time: 51785,
        }),
        {
          EditorVideoEffect.intensityParam: 0.7,
          EffectSettingKeys.date: 20261202,
          EffectSettingKeys.dateFormat: DateStampLayout.dayMonthYearDots.index,
          EditorVideoEffect.stampParam: [0, 2, 10, 1, 2, 10, 2, 0, 2, 6],
          EffectSettingKeys.time: 51785,
        },
      );
    });

    test('starts the clock at midnight without a stored time', () {
      final params = cctvTimestampParams({EffectSettingKeys.date: 20260305});

      expect(params[EffectSettingKeys.time], 0);
      expect(params[EditorVideoEffect.stampParam], hasLength(10));
    });

    test('leaves out the day and the clock while the timestamp is off', () {
      final params = cctvTimestampParams({
        EffectSettingKeys.stamp: false,
        EffectSettingKeys.date: 20261202,
        EffectSettingKeys.time: 51785,
      });

      expect(params[EditorVideoEffect.stampParam], isEmpty);
      expect(params.containsKey(EffectSettingKeys.time), isFalse);
    });

    test('is what the security cam is rendered with', () {
      final map = TransitionTimelineMap.fromClips([
        DivineVideoClip(
          id: 'a',
          video: EditorVideo.file('${Directory.systemTemp.path}/a.mp4'),
          duration: const Duration(seconds: 3),
          recordedAt: DateTime(2026),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
        ),
      ]);
      final cctv = EditorVideoEffect.of(
        id: 'c',
        type: EditorEffectType.cctv,
        intensity: 0.7,
        settings: {
          EffectSettingKeys.date: 19981224,
          EffectSettingKeys.dateFormat:
              DateStampLayout.monthDayYearSlashes.index,
          EffectSettingKeys.time: 3600,
        },
      ).custom!;

      final rendered = customVideoEffectsOnOutput([cctv], map).single;

      expect(rendered.params[EditorVideoEffect.stampParam], [
        1, 2, 11, 2, 4, 11, 1, 9, 9, 8, //
      ]);
      expect(rendered.params[EffectSettingKeys.time], 3600);
      expect(rendered.params[EditorVideoEffect.intensityParam], 0.7);
    });
  });

  group('cctvTimestampGlyphs', () {
    test('writes the day, a space and the clock in glyphs of the atlas', () {
      final glyphs = cctvTimestampGlyphs([0, 2, 10], 86399);

      expect(glyphs, [0, 2, 10, -1, 2, 3, 18, 5, 9, 18, 5, 9]);
      expect(glyphs.length, lessThanOrEqualTo(cctvTimestampSlots));
    });

    test('fits the longest day and the clock in the slots the renderers '
        'draw', () {
      final day = DateStampLayout.yearMonthDayDashes.glyphs(20261231);

      expect(cctvTimestampGlyphs(day, 0), hasLength(19));
      expect(cctvTimestampSlots, greaterThanOrEqualTo(19));
    });

    test('writes the clock alone without a day, and nothing without a '
        'time', () {
      expect(cctvTimestampGlyphs(const [], 3661), [0, 1, 18, 0, 1, 18, 0, 1]);
      expect(cctvTimestampGlyphs(const [0, 2], null), isEmpty);
    });
  });

  group(EditorEffectPlacement, () {
    test('places the intros at the start and the outros at the end, and '
        'every other effect over the whole video', () {
      final intros = [
        EditorEffectType.introFade,
        EditorEffectType.introCircle,
        EditorEffectType.introCinema,
        EditorEffectType.introCurtain,
        EditorEffectType.introFocus,
        EditorEffectType.introTv,
        EditorEffectType.introCountdown,
        EditorEffectType.introGlitch,
        EditorEffectType.introPixelate,
        EditorEffectType.introShutter,
        EditorEffectType.introBlinds,
        EditorEffectType.introEyes,
        EditorEffectType.introInk,
        EditorEffectType.introZipper,
        EditorEffectType.introBurn,
        EditorEffectType.introFog,
        EditorEffectType.introWiper,
        EditorEffectType.introScratchCard,
        EditorEffectType.introBalloons,
        EditorEffectType.introClouds,
        EditorEffectType.introPetals,
      ];
      final outros = [
        EditorEffectType.outroFade,
        EditorEffectType.outroCircle,
        EditorEffectType.outroCinema,
        EditorEffectType.outroCurtain,
        EditorEffectType.outroFocus,
        EditorEffectType.outroTv,
        EditorEffectType.outroGlitch,
        EditorEffectType.outroPixelate,
        EditorEffectType.outroShutter,
        EditorEffectType.outroBlinds,
        EditorEffectType.outroEyes,
        EditorEffectType.outroInk,
        EditorEffectType.outroZipper,
        EditorEffectType.outroBurn,
        EditorEffectType.outroFog,
        EditorEffectType.outroWiper,
        EditorEffectType.outroScratchCard,
        EditorEffectType.outroBalloons,
        EditorEffectType.outroClouds,
        EditorEffectType.outroPetals,
      ];
      for (final type in EditorEffectType.values) {
        expect(
          type.placement,
          intros.contains(type)
              ? EditorEffectPlacement.opening
              : outros.contains(type)
              ? EditorEffectPlacement.ending
              : EditorEffectPlacement.wholeVideo,
          reason: type.name,
        );
        expect(
          type.isIntroOutro,
          type.category == EditorEffectCategory.intro ||
              type.category == EditorEffectCategory.outro,
          reason: type.name,
        );
        expect(
          type.introOutroLook != null,
          type.isIntroOutro,
          reason: type.name,
        );
      }
    });
  });

  group('introOutroCoverage', () {
    test('covers an intro at its start and an outro at its end, halfway in '
        'the middle', () {
      for (final (ending, start, end) in [
        (false, 1.0, 0.0),
        (true, 0.0, 1.0),
      ]) {
        expect(introOutroCoverage(0, ending: ending), start);
        expect(introOutroCoverage(0.5, ending: ending), 0.5);
        expect(introOutroCoverage(1, ending: ending), end);
        expect(introOutroCoverage(1.4, ending: ending), end);
      }
    });

    test('eases out of and into rest without a jolt', () {
      // Smootherstep: the first step moves less than smoothstep's 3 p².
      const step = 0.01;
      expect(introOutroCoverage(step, ending: true), lessThan(3 * step * step));
      expect(
        1 - introOutroCoverage(1 - step, ending: true),
        lessThan(3 * step * step),
      );
    });
  });

  group('introOutroSwing', () {
    test('rests at both ends of the window', () {
      for (final ending in [false, true]) {
        expect(introOutroSwing(0, ending: ending), 0);
        expect(introOutroSwing(1, ending: ending), 0);
      }
    });

    test("trails behind a closing outro's motion and ahead of an opening "
        "intro's", () {
      expect(introOutroSwing(0.4, ending: true), greaterThan(0.5));
      expect(
        introOutroSwing(0.4, ending: false),
        -introOutroSwing(0.4, ending: true),
      );
    });

    test('swings a little past as the curtain stops', () {
      final late = introOutroSwing(0.85, ending: true);

      expect(late, lessThan(0));
      expect(late, greaterThan(-0.3));
    });
  });

  group('defaultVideoEffectWindow', () {
    const end = Duration(milliseconds: 6300);

    test('leaves an effect over the whole video open at both ends', () {
      expect(
        defaultVideoEffectWindow(EditorEffectType.snow, timelineEnd: end),
        (startTime: null, endTime: null),
      );
    });

    test('places an intro over the first second', () {
      expect(
        defaultVideoEffectWindow(EditorEffectType.introFade, timelineEnd: end),
        (startTime: Duration.zero, endTime: introOutroEffectDuration),
      );
    });

    test('places the countdown over the first second and a half, half a '
        'second for each number, within a shorter video', () {
      expect(countdownEffectDuration, const Duration(milliseconds: 1500));
      expect(
        defaultVideoEffectWindow(
          EditorEffectType.introCountdown,
          timelineEnd: end,
        ),
        (startTime: Duration.zero, endTime: countdownEffectDuration),
      );
      expect(
        defaultVideoEffectWindow(
          EditorEffectType.introCountdown,
          timelineEnd: const Duration(milliseconds: 1200),
        ),
        (startTime: Duration.zero, endTime: const Duration(milliseconds: 1200)),
      );
    });

    test('places an outro over the last second, open to the end', () {
      expect(
        defaultVideoEffectWindow(EditorEffectType.outroFade, timelineEnd: end),
        (startTime: const Duration(milliseconds: 5300), endTime: null),
      );
    });

    test('keeps an intro or outro within a video shorter than a second', () {
      const short = Duration(milliseconds: 600);

      expect(
        defaultVideoEffectWindow(
          EditorEffectType.introCircle,
          timelineEnd: short,
        ),
        (startTime: Duration.zero, endTime: short),
      );
      expect(
        defaultVideoEffectWindow(
          EditorEffectType.outroCircle,
          timelineEnd: short,
        ),
        (startTime: Duration.zero, endTime: null),
      );
    });

    test('places an intro over the first second and an outro over the '
        'whole video while the end of the video is unknown', () {
      expect(
        defaultVideoEffectWindow(EditorEffectType.introCurtain),
        (startTime: Duration.zero, endTime: introOutroEffectDuration),
      );
      expect(
        defaultVideoEffectWindow(EditorEffectType.outroCurtain),
        (startTime: null, endTime: null),
      );
    });
  });

  group('effect fades', () {
    DivineVideoClip clip(String id, {ClipTransition? transition}) =>
        DivineVideoClip(
          id: id,
          video: EditorVideo.file('${Directory.systemTemp.path}/$id.mp4'),
          duration: const Duration(seconds: 3),
          recordedAt: DateTime(2026),
          targetAspectRatio: model.AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          transition: transition,
        );

    // Two 3 s clips, so 6 s of editor timeline and of exported video.
    final plain = TransitionTimelineMap.fromClips([clip('a'), clip('b')]);

    Duration ms(int milliseconds) => Duration(milliseconds: milliseconds);
    Duration same(Duration editorTime) => editorTime;
    Duration slowed(Duration editorTime) => editorTime * 2;

    CustomVideoEffect swirl({
      int fadeInMs = 0,
      int fadeOutMs = 0,
      Duration? start = const Duration(seconds: 1),
      Duration? end = const Duration(seconds: 4),
    }) => CustomVideoEffect(
      id: swirlVideoEffectId,
      params: {
        EditorVideoEffect.intensityParam: 0.7,
        if (fadeInMs > 0) EditorVideoEffect.fadeInParam: fadeInMs * 1000,
        if (fadeOutMs > 0) EditorVideoEffect.fadeOutParam: fadeOutMs * 1000,
      },
      startTime: start,
      endTime: end,
    );

    group('loopingEffectWindowUs', () {
      CustomVideoEffect looping(
        EditorEffectType type, {
        Duration? end = const Duration(seconds: 4),
        bool onBeat = false,
        int fadeInMs = 0,
        int fadeOutMs = 0,
      }) => CustomVideoEffect(
        id: type.customId!,
        params: {
          EditorVideoEffect.intensityParam: 0.7,
          if (onBeat) EditorVideoEffect.onBeatParam: true,
          if (fadeInMs > 0) EditorVideoEffect.fadeInParam: fadeInMs * 1000,
          if (fadeOutMs > 0) EditorVideoEffect.fadeOutParam: fadeOutMs * 1000,
        },
        startTime: const Duration(seconds: 1),
        endTime: end,
      );

      test(
        'hands the handheld sway, the speed lines, the hologram, the '
        'film burn, the firelight, the pixel stretch, the rainbow cycle, the '
        'slow zoom, the 3D tilt, the instant photo, the vinyl record, the '
        'lenticular card, the day and night, the four seasons, the cube, the '
        'snow cover, the endless zoom, the zoetrope and the confetti cannon '
        'how long their window '
        'lasts, which they repeat, burn through, blend their flicker or drift '
        'back over, fit whole turns into, zoom over or develop within',
        () {
          for (final type in [
            EditorEffectType.handheldSway,
            EditorEffectType.speedLines,
            EditorEffectType.hologram,
            EditorEffectType.filmBurn,
            EditorEffectType.firelight,
            EditorEffectType.pixelStretch,
            EditorEffectType.rainbowCycle,
            EditorEffectType.slowZoom,
            EditorEffectType.tilt3d,
            EditorEffectType.instantPhoto,
            EditorEffectType.frost,
            EditorEffectType.vinyl,
            EditorEffectType.lenticular,
            EditorEffectType.dayNight,
            EditorEffectType.fourSeasons,
            EditorEffectType.videoCube,
            EditorEffectType.snowCover,
            EditorEffectType.endlessZoom,
            EditorEffectType.zoetrope,
            EditorEffectType.confettiCannon,
          ]) {
            expect(
              customVideoEffectRenderParams(looping(type), plain, const []),
              {
                EditorVideoEffect.intensityParam: 0.7,
                EditorVideoEffect.durationParam: 3000000,
              },
              reason: type.name,
            );
          }
        },
      );

      test('hands the tiny planet how long its window lasts, which its spin '
          'turns whole times over, and keeps its settings', () {
        const planet = CustomVideoEffect(
          id: tinyPlanetVideoEffectId,
          params: {
            EditorVideoEffect.intensityParam: 0.7,
            EffectSettingKeys.spin: 2,
            EffectSettingKeys.direction: -1,
          },
          startTime: Duration(seconds: 1),
          endTime: Duration(seconds: 4),
        );

        expect(customVideoEffectRenderParams(planet, plain, const []), {
          EditorVideoEffect.intensityParam: 0.7,
          EffectSettingKeys.spin: 2,
          EffectSettingKeys.direction: -1,
          EditorVideoEffect.durationParam: 3000000,
        });
      });

      test('keeps tiny planet fades and spin duration aligned with exportEnd '
          'when previewing throughAllClips past the export limit', () {
        final long = TransitionTimelineMap.fromClips([
          clip('a').copyWith(duration: ms(10000)),
        ]);
        const planet = CustomVideoEffect(
          id: tinyPlanetVideoEffectId,
          params: {
            EditorVideoEffect.intensityParam: 0.7,
            EffectSettingKeys.spin: 1,
            EditorVideoEffect.fadeInParam: 1000000,
            EditorVideoEffect.fadeOutParam: 1000000,
          },
        );

        expect(
          customVideoEffectRenderParams(planet, long.throughAllClips, const []),
          customVideoEffectRenderParams(planet, long, const []),
        );
      });

      test('keeps fades mapped on throughAllClips when a looping effect starts '
          'past exportEnd', () {
        final long = TransitionTimelineMap.fromClips([
          clip('a').copyWith(duration: ms(10000)),
        ]);
        const planet = CustomVideoEffect(
          id: tinyPlanetVideoEffectId,
          params: {
            EditorVideoEffect.intensityParam: 0.7,
            EffectSettingKeys.spin: 1,
            EditorVideoEffect.fadeInParam: 1000000,
            EditorVideoEffect.fadeOutParam: 1000000,
          },
          startTime: Duration(seconds: 7),
          endTime: Duration(seconds: 10),
        );

        expect(
          customVideoEffectRenderParams(
            planet,
            long.throughAllClips,
            const [],
            toPlayer: slowed,
          ),
          {
            EditorVideoEffect.intensityParam: 0.7,
            EffectSettingKeys.spin: 1,
            EditorVideoEffect.fadeInParam: 2000000,
            EditorVideoEffect.fadeOutParam: 2000000,
            EditorVideoEffect.durationParam: 6000000,
          },
        );
      });

      test('ends a window without an end where the video loops, so one '
          'over the whole video loops without a jump', () {
        final sway = looping(EditorEffectType.handheldSway, end: null);

        expect(loopingEffectWindowUs(sway, plain), 5000000);
        expect(
          customVideoEffectRenderParams(
            sway,
            plain,
            const [],
          )?[EditorVideoEffect.durationParam],
          5000000,
        );
      });

      test('ends a window without an end where the export stops on a map '
          'through all clips', () {
        final long = TransitionTimelineMap.fromClips([
          clip('a').copyWith(duration: ms(10000)),
        ]).throughAllClips;

        // From 1 s to where the export stops at 6.3 s.
        expect(
          loopingEffectWindowUs(
            looping(EditorEffectType.handheldSway, end: null),
            long,
          ),
          5300000,
        );
      });

      test('counts on the player when one maps the timeline', () {
        expect(
          customVideoEffectRenderParams(
            looping(EditorEffectType.speedLines),
            plain,
            const [],
            toPlayer: slowed,
          )?[EditorVideoEffect.durationParam],
          6000000,
        );
      });

      test('keeps the window of a sway that also fades', () {
        final params = customVideoEffectRenderParams(
          looping(EditorEffectType.handheldSway, fadeOutMs: 500),
          plain,
          const [],
        );

        expect(params?[EditorVideoEffect.durationParam], 3000000);
        expect(params?[EditorVideoEffect.fadeOutParam], 500000);
      });

      test('ends the window of one that fades where the export stops on a '
          'map through all clips, so the preview moves and fades as the '
          'export does', () {
        final exported = TransitionTimelineMap.fromClips([
          clip('a').copyWith(duration: ms(10000)),
        ]);
        for (final type in [
          EditorEffectType.handheldSway,
          EditorEffectType.speedLines,
          EditorEffectType.hologram,
          EditorEffectType.filmBurn,
          EditorEffectType.firelight,
          EditorEffectType.slowZoom,
        ]) {
          final effect = looping(
            type,
            end: null,
            fadeInMs: 500,
            fadeOutMs: 500,
          );
          final onExport = customVideoEffectRenderParams(
            effect,
            exported,
            const [],
          );

          // From 1 s to where the export stops at 6.3 s.
          expect(
            onExport?[EditorVideoEffect.durationParam],
            5300000,
            reason: type.name,
          );
          expect(
            customVideoEffectRenderParams(
              effect,
              exported.throughAllClips,
              const [],
            ),
            onExport,
            reason: type.name,
          );
        }
      });

      test('caps a faded looping effect at the export cutoff on a map through '
          'all clips so preview and export agree', () {
        final exportMap = TransitionTimelineMap.fromClips([
          clip('a').copyWith(duration: ms(10000)),
        ]);
        final previewMap = exportMap.throughAllClips;
        const fadedRainbow = CustomVideoEffect(
          id: rainbowCycleVideoEffectId,
          params: {
            EditorVideoEffect.intensityParam: 1.0,
            EditorVideoEffect.fadeInParam: 100000,
          },
          startTime: Duration(seconds: 5),
        );

        final previewParams = customVideoEffectRenderParams(
          fadedRainbow,
          previewMap,
          const [],
        );
        final exportParams = customVideoEffectRenderParams(
          fadedRainbow,
          exportMap,
          const [],
        );

        expect(previewParams, exportParams);
        expect(previewParams?[EditorVideoEffect.durationParam], 1300000);
        expect(previewParams?[EditorVideoEffect.fadeInParam], 100000);
      });

      test('hands speed lines on the beat their beats instead', () {
        final params = customVideoEffectRenderParams(
          looping(EditorEffectType.speedLines, onBeat: true),
          plain,
          [ms(1500), ms(2500)],
        );

        expect(params?[EditorVideoEffect.beatsParam], [500000, 1500000]);
        expect(params, isNot(contains(EditorVideoEffect.durationParam)));
      });

      test('leaves the window off the other effects', () {
        expect(
          customVideoEffectRenderParams(swirl(), plain, const []),
          isNot(contains(EditorVideoEffect.durationParam)),
        );
      });
    });

    group('renderedEffectFades', () {
      test('is null for an effect that does not fade', () {
        expect(
          renderedEffectFades(
            fadeIn: Duration.zero,
            fadeOut: Duration.zero,
            start: ms(1000),
            end: ms(4000),
            toRendered: same,
          ),
          isNull,
        );
      });

      test('keeps fades that fit the window as they are', () {
        expect(
          renderedEffectFades(
            fadeIn: ms(500),
            fadeOut: ms(1000),
            start: ms(1000),
            end: ms(4000),
            toRendered: same,
          ),
          (fadeIn: ms(500), fadeOut: ms(1000), window: ms(3000)),
        );
      });

      test('shrinks fades that outlast the window until they meet', () {
        expect(
          renderedEffectFades(
            fadeIn: ms(3000),
            fadeOut: ms(1000),
            start: ms(1000),
            end: ms(3000),
            toRendered: same,
          ),
          (fadeIn: ms(1500), fadeOut: ms(500), window: ms(2000)),
        );
      });

      test("counts on the renderer's timeline", () {
        expect(
          renderedEffectFades(
            fadeIn: ms(500),
            fadeOut: ms(1000),
            start: ms(1000),
            end: ms(4000),
            toRendered: slowed,
          ),
          (fadeIn: ms(1000), fadeOut: ms(2000), window: ms(6000)),
        );
      });
    });

    group('customVideoEffectRenderParams', () {
      test('hands a fading effect its fades and how long its window lasts', () {
        final params = customVideoEffectRenderParams(
          swirl(fadeInMs: 500, fadeOutMs: 1000),
          plain,
          const [],
        );

        expect(params?[EditorVideoEffect.fadeInParam], 500000);
        expect(params?[EditorVideoEffect.fadeOutParam], 1000000);
        expect(params?[EditorVideoEffect.durationParam], 3000000);
        expect(params?[EditorVideoEffect.intensityParam], 0.7);
      });

      test('fades out where the video loops for a window without an end', () {
        final params = customVideoEffectRenderParams(
          swirl(fadeOutMs: 1000, end: null),
          plain,
          const [],
        );

        expect(params?[EditorVideoEffect.fadeInParam], 0);
        expect(params?[EditorVideoEffect.fadeOutParam], 1000000);
        expect(params?[EditorVideoEffect.durationParam], 5000000);
      });

      test('counts the fades on the player when one maps the timeline', () {
        final params = customVideoEffectRenderParams(
          swirl(fadeInMs: 500, fadeOutMs: 1000),
          plain,
          const [],
          toPlayer: slowed,
        );

        expect(params?[EditorVideoEffect.fadeInParam], 1000000);
        expect(params?[EditorVideoEffect.fadeOutParam], 2000000);
        expect(params?[EditorVideoEffect.durationParam], 6000000);
      });

      test('leaves an effect that does not fade as it is', () {
        final effect = swirl();

        expect(
          customVideoEffectRenderParams(effect, plain, const []),
          effect.params,
        );
      });
    });

    group('videoEffectsOnOutput', () {
      EditorVideoEffect vignette({Duration? end}) => EditorVideoEffect(
        id: 'vignette',
        effect: VideoEffect(
          type: VideoEffectType.vignette,
          intensity: 0.7,
          startTime: const Duration(seconds: 1),
          endTime: end,
          params: const {
            VideoEffectParams.size: 1.5,
            EditorVideoEffect.fadeInParam: 500000,
            EditorVideoEffect.fadeOutParam: 1000000,
          },
        ),
      );

      test('hands a built-in effect its fades as its own, not as params', () {
        final onOutput = videoEffectsOnOutput([
          vignette(end: const Duration(seconds: 4)),
        ], plain).single;

        expect(onOutput.fadeIn, ms(500));
        expect(onOutput.fadeOut, ms(1000));
        expect(onOutput.params, const {VideoEffectParams.size: 1.5});
      });

      test('shrinks the fades to fit a window that ends where the video '
          'loops', () {
        // 1.5 s of fades over the 1 s left before the loop point at 6 s.
        final onOutput = videoEffectsOnOutput([
          EditorVideoEffect(
            id: 'vignette',
            effect: vignette().effect!.copyWith(
              startTime: const Duration(seconds: 5),
            ),
          ),
        ], plain).single;

        expect(onOutput.fadeIn, const Duration(microseconds: 333333));
        expect(onOutput.fadeOut, const Duration(microseconds: 666666));
      });

      test('ends a window that runs past the loop point there, so its fade '
          'out ends there too', () {
        // A 400 ms loop-restart dissolve ends the exported video at 5.6 s,
        // while the effect runs to the end of the 6 s editor timeline.
        final looped = TransitionTimelineMap.fromClips([
          clip('a'),
          clip(
            'b',
            transition: const ClipTransition(
              type: ClipTransitionType.dissolve,
              duration: Duration(milliseconds: 400),
            ),
          ),
        ]);

        final onOutput = videoEffectsOnOutput([
          vignette(end: const Duration(seconds: 6)),
        ], looped).single;

        expect(onOutput.endTime, ms(5600));
        expect(onOutput.fadeOut, ms(1000));
      });
    });

    group('withFades', () {
      test('stores the fades in the params of a custom effect, and none '
          'of zero', () {
        final effect = EditorVideoEffect.custom(
          id: 'swirl',
          custom: swirl(),
        ).withFades(fadeIn: ms(500), fadeOut: Duration.zero);

        expect(effect.fadeIn, ms(500));
        expect(effect.fadeOut, Duration.zero);
        expect(effect.hasFade, isTrue);
        expect(effect.custom?.params, {
          EditorVideoEffect.intensityParam: 0.7,
          EditorVideoEffect.fadeInParam: 500000,
        });
        expect(effect.startTime, const Duration(seconds: 1));
        expect(effect.endTime, const Duration(seconds: 4));
      });

      test('stores the fades among the params of a built-in effect', () {
        final effect = const EditorVideoEffect(
          id: 'vignette',
          effect: VideoEffect(
            type: VideoEffectType.vignette,
            params: {VideoEffectParams.size: 1.5},
          ),
        ).withFades(fadeIn: ms(250), fadeOut: ms(750));

        expect(effect.effect?.params, const {
          VideoEffectParams.size: 1.5,
          EditorVideoEffect.fadeInParam: 250000,
          EditorVideoEffect.fadeOutParam: 750000,
        });
        expect(effect.fadeIn, ms(250));
        expect(effect.fadeOut, ms(750));
      });

      test('takes the fades out again when set back to zero', () {
        final plainSwirl = EditorVideoEffect.custom(
          id: 'swirl',
          custom: swirl(),
        );
        final faded = plainSwirl.withFades(fadeIn: ms(500), fadeOut: ms(500));

        expect(
          faded.withFades(fadeIn: Duration.zero, fadeOut: Duration.zero),
          plainSwirl,
        );
      });

      test('gives no fades to an intro or the split screen', () {
        final intro = EditorVideoEffect.of(
          id: 'intro',
          type: EditorEffectType.introFade,
          intensity: 0.5,
        ).withFades(fadeIn: ms(500), fadeOut: ms(500));
        final split = const EditorVideoEffect(
          id: 'split',
          effect: VideoEffect(type: VideoEffectType.splitScreen),
        ).withFades(fadeIn: ms(500), fadeOut: ms(500));

        expect(intro.hasFade, isFalse);
        expect(
          intro.custom?.params,
          isNot(contains(EditorVideoEffect.fadeInParam)),
        );
        expect(split.hasFade, isFalse);
        expect(split.effect?.params, isEmpty);
      });
    });
  });

  group('effects that follow the sound', () {
    DivineVideoClip clip(String id) => DivineVideoClip(
      id: id,
      video: EditorVideo.file('${Directory.systemTemp.path}/$id.mp4'),
      duration: const Duration(seconds: 3),
      recordedAt: DateTime(2026),
      targetAspectRatio: model.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
    );

    // Two 3 s clips, so 6 s of editor timeline and of exported video.
    final plain = TransitionTimelineMap.fromClips([clip('a'), clip('b')]);

    // A second of silence, then a bass line to the end: the bass climbs a
    // sixth a row from 1 s on and is at the top from 1.083 s.
    final energies = Float32List(6 * audioBandFrameRate * audioBandCount);
    for (var row = audioBandFrameRate; row < 6 * audioBandFrameRate; row++) {
      energies[row * audioBandCount] = 1;
    }
    final levels = EffectSoundLevels.of(energies);

    Duration ms(int milliseconds) => Duration(milliseconds: milliseconds);
    const step = EffectSoundLevels.step;

    EditorVideoEffect swirl({EffectSoundBand? band = EffectSoundBand.bass}) =>
        EditorVideoEffect.of(
          id: 'swirl',
          type: EditorEffectType.swirl,
          intensity: 0.7,
          startTime: const Duration(seconds: 1),
          endTime: const Duration(seconds: 4),
          soundBand: band,
        );

    EditorVideoEffect vignette({
      EffectSoundBand? band = EffectSoundBand.bass,
    }) => EditorVideoEffect.of(
      id: 'vignette',
      type: const EditorEffectType.builtIn(VideoEffectType.vignette),
      intensity: 0.7,
      startTime: const Duration(seconds: 1),
      endTime: const Duration(seconds: 4),
      soundBand: band,
    );

    group('soundBand', () {
      test('stores the part of the sound a custom effect follows', () {
        expect(swirl().soundBand, EffectSoundBand.bass);
        expect(
          swirl().custom?.params[EditorVideoEffect.soundBandParam],
          EffectSoundBand.bass.param,
        );
        expect(swirl(band: null).custom?.params, {
          EditorVideoEffect.intensityParam: 0.7,
        });
      });

      test('stores it among the params of a built-in effect', () {
        expect(vignette().soundBand, EffectSoundBand.bass);
        expect(vignette().effect?.params, {
          EditorVideoEffect.soundBandParam: EffectSoundBand.bass.param
              .toDouble(),
        });
        expect(vignette(band: null).effect?.params, isEmpty);
      });

      test('gives none to an effect that cannot follow the sound', () {
        final intro = EditorVideoEffect.of(
          id: 'intro',
          type: EditorEffectType.introFade,
          intensity: 0.5,
          soundBand: EffectSoundBand.whole,
        );

        expect(intro.soundBand, isNull);
        expect(
          intro.custom?.params,
          isNot(contains(EditorVideoEffect.soundBandParam)),
        );
      });

      test('keeps it when the effect is moved or fades', () {
        final moved = vignette().retimed(startTime: ms(500), endTime: null);
        final faded = swirl().withFades(fadeIn: ms(500), fadeOut: ms(500));

        expect(moved.soundBand, EffectSoundBand.bass);
        expect(faded.soundBand, EffectSoundBand.bass);
      });
    });

    group('videoEffectsOnOutput', () {
      test('gives a built-in effect a strength curve through the levels '
          'of its part of the sound', () {
        final onOutput = videoEffectsOnOutput(
          [vignette()],
          plain,
          soundLevels: levels,
        ).single;
        final curve = onOutput.strengthCurve!;

        expect(curve.points.first.time, ms(1000));
        expect(curve.points.last.time, ms(4000));
        expect(curve.strengthAt(ms(1000)), closeTo(1 / 6, 1e-3));
        expect(curve.strengthAt(ms(1000) + step * 3), closeTo(4 / 6, 1e-3));
        expect(curve.strengthAt(ms(3000)), 1);
        expect(onOutput.params, isEmpty);
      });

      test('keeps the strength while the sound is not read', () {
        final onOutput = videoEffectsOnOutput([vignette()], plain).single;

        expect(onOutput.strengthCurve, isNull);
        expect(onOutput.params, isEmpty);
      });

      test('leaves an effect that follows no sound as it is', () {
        expect(
          videoEffectsOnOutput(
            [vignette(band: null)],
            plain,
            soundLevels: levels,
          ).single.strengthCurve,
          isNull,
        );
      });
    });

    group('customVideoEffectRenderParams', () {
      test('hands a custom effect the levels of its part of the sound over '
          'its window', () {
        final params = customVideoEffectRenderParams(
          swirl().custom!,
          plain,
          const [],
          soundLevels: levels,
        )!;
        final soundLevels =
            params[EditorVideoEffect.soundLevelsParam]! as List<double>;

        expect(
          params[EditorVideoEffect.soundLevelStepParam],
          step.inMicroseconds,
        );
        // 3 s of window, a level every step up to and past its end.
        expect(soundLevels.length, 182);
        expect(soundLevels[0], closeTo(1 / 6, 1e-3));
        expect(soundLevels[3], closeTo(4 / 6, 1e-3));
        expect(soundLevels.last, 1);
      });

      test('lays the levels out on the player when one maps the timeline', () {
        final params = customVideoEffectRenderParams(
          swirl().custom!,
          plain,
          const [],
          toPlayer: (editorTime) => editorTime * 2,
          fromPlayer: (playerTime) => playerTime ~/ 2,
          soundLevels: levels,
        )!;
        final soundLevels =
            params[EditorVideoEffect.soundLevelsParam]! as List<double>;

        // Twice as long on the player, so twice as many steps.
        expect(soundLevels.length, 362);
        expect(soundLevels[0], closeTo(1 / 6, 1e-3));
        expect(soundLevels[6], closeTo(4 / 6, 1e-3));
      });

      test('keeps the strength while the sound is not read', () {
        final effect = swirl().custom!;

        expect(
          customVideoEffectRenderParams(effect, plain, const []),
          effect.params,
        );
      });

      test('reaches every custom effect on the exported video', () {
        final onOutput = customVideoEffectsOnOutput(
          [swirl().custom!],
          plain,
          soundLevels: levels,
        ).single;

        expect(
          onOutput.params[EditorVideoEffect.soundLevelsParam],
          hasLength(182),
        );
      });
    });
  });

  group('shape mask', () {
    Duration ms(int milliseconds) => Duration(milliseconds: milliseconds);

    const mask = LayerShapeMask(
      shape: LayerShapeMaskShape.ellipse,
      center: Offset(0.25, 0.5),
      keyframes: [
        LayerShapeMaskKeyframe(
          time: Duration(seconds: 1),
          center: Offset(0.75, 0.5),
        ),
      ],
    );

    final builtIn = const EditorVideoEffect(
      id: 'pixelate',
      effect: VideoEffect.pixelate(
        intensity: 0.5,
        startTime: Duration(seconds: 1),
        endTime: Duration(seconds: 4),
      ),
    ).withShapeMask(mask);
    final custom = const EditorVideoEffect.custom(
      id: 'swirl',
      custom: CustomVideoEffect(
        id: swirlVideoEffectId,
        params: {EditorVideoEffect.intensityParam: 0.7},
        startTime: Duration(seconds: 1),
        endTime: Duration(seconds: 4),
      ),
    ).withShapeMask(mask);

    test('is kept by a built-in and a custom effect, and read back', () {
      for (final entry in [builtIn, custom]) {
        expect(entry.shapeMask, mask);
        expect(
          EditorVideoEffect.fromMap(entry.toMap(), fallbackId: 'other'),
          entry,
        );
        expect(entry.withShapeMask(null).shapeMask, isNull);
      }
    });

    test('moves along with a moved effect', () {
      for (final entry in [builtIn, custom]) {
        final moved = entry.retimed(
          startTime: const Duration(seconds: 2),
          endTime: const Duration(seconds: 5),
        );

        expect(moved.shapeMask, mask);
      }
    });

    test('stays on its frames when the start is trimmed', () {
      for (final entry in [builtIn, custom]) {
        final trimmed = entry.retimed(
          startTime: ms(1500),
          endTime: const Duration(seconds: 4),
          keepsMaskOnFrames: true,
        );

        // The keyframe at 2 s on the timeline is half a second from the new
        // start.
        expect(trimmed.shapeMask!.keyframes.single.time, ms(500));
      }
    });

    test('is kept through fades', () {
      for (final entry in [builtIn, custom]) {
        expect(
          entry.withFades(fadeIn: ms(500), fadeOut: ms(500)).shapeMask,
          mask,
        );
      }
    });

    test('is kept on the second part of a cut, on its frames', () {
      final echo = const EditorVideoEffect.custom(
        id: 'echo',
        custom: CustomVideoEffect(
          id: echoVideoEffectId,
          params: {EditorVideoEffect.intensityParam: 0.5},
          startTime: Duration(seconds: 1),
          endTime: Duration(seconds: 5),
        ),
      ).withShapeMask(mask);
      const longExposure = EditorVideoEffect.custom(
        id: 'kept',
        custom: CustomVideoEffect(
          id: longExposureVideoEffectId,
          params: {EditorVideoEffect.intensityParam: 0.5},
          startTime: Duration(seconds: 2),
          endTime: Duration(seconds: 3),
        ),
      );

      final separated = withoutExclusiveOverlaps(
        [echo, longExposure],
        keepId: 'kept',
        createId: () => 'echo_2',
      )!;

      final head = separated.firstWhere((e) => e.id == 'echo');
      final tail = separated.firstWhere((e) => e.id == 'echo_2');
      expect(head.shapeMask, mask);
      // Its keyframe at 2 s on the timeline lies a second before the tail.
      expect(
        tail.shapeMask!.keyframes.single.time,
        const Duration(seconds: -1),
      );
    });

    group('on the exported video', () {
      DivineVideoClip clip(String id, {ClipTransition? transition}) =>
          DivineVideoClip(
            id: id,
            video: EditorVideo.file('${Directory.systemTemp.path}/$id.mp4'),
            duration: const Duration(seconds: 3),
            recordedAt: DateTime(2026),
            targetAspectRatio: model.AspectRatio.vertical,
            originalAspectRatio: 9 / 16,
            transition: transition,
          );

      // Two 3 s clips joined by a 400 ms dissolve: 5.6 s of exported video.
      final compressed = TransitionTimelineMap.fromClips([
        clip(
          'a',
          transition: const ClipTransition(
            type: ClipTransitionType.dissolve,
            duration: Duration(milliseconds: 400),
          ),
        ),
        clip('b'),
      ]);
      // A keyframe 3 s after a start at 1 s, at 4 s on the editor timeline,
      // past the dissolve.
      final late = mask.copyWith(
        keyframes: [
          mask.keyframes.single.copyWith(time: const Duration(seconds: 3)),
        ],
      );

      test("counts a built-in effect's keyframes on the exported video", () {
        final onOutput = videoEffectsOnOutput([
          builtIn.withShapeMask(late),
        ], compressed).single;

        expect(onOutput.shapeMask!.keyframes.single.time, ms(2600));
        expect(onOutput.shapeMask!.center, mask.center);
      });

      test("counts a custom effect's keyframes on the exported video", () {
        final onOutput = customVideoEffectsOnOutput([
          custom.withShapeMask(late).custom!,
        ], compressed).single;

        expect(onOutput.shapeMask!.keyframes.single.time, ms(2600));
      });

      test('leaves an effect without a mask without one', () {
        expect(
          videoEffectsOnOutput([
            builtIn.withShapeMask(null),
          ], compressed).single.shapeMask,
          isNull,
        );
      });
    });
  });

  group('centre that follows an object', () {
    DivineVideoClip clip(String id) => DivineVideoClip(
      id: id,
      video: EditorVideo.file('${Directory.systemTemp.path}/$id.mp4'),
      duration: const Duration(seconds: 3),
      recordedAt: DateTime(2026),
      targetAspectRatio: model.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
    );

    // Two 3 s clips, so 6 s of editor timeline and of exported video.
    final plain = TransitionTimelineMap.fromClips([clip('a'), clip('b')]);

    Duration ms(int milliseconds) => Duration(milliseconds: milliseconds);
    const step = EffectCenterPath.step;

    // From the top left to the right over the effect's first second.
    final path = EffectCenterPath(const [
      (time: Duration.zero, center: Offset(0.2, 0.2)),
      (time: Duration(seconds: 1), center: Offset(0.8, 0.6)),
    ]);

    EditorVideoEffect swirl() => EditorVideoEffect.of(
      id: 'swirl',
      type: EditorEffectType.swirl,
      intensity: 0.7,
      startTime: const Duration(seconds: 1),
      endTime: const Duration(seconds: 4),
    ).withCenterPath(path);

    group('canFollowObject', () {
      test('is offered by each effect with a centre to move', () {
        expect(
          EditorEffectType.values.where((type) => type.canFollowObject),
          unorderedEquals([
            EditorEffectType.fisheye,
            EditorEffectType.pinch,
            EditorEffectType.swirl,
            EditorEffectType.ripple,
            EditorEffectType.shatteredGlass,
            EditorEffectType.brokenScreen,
            EditorEffectType.blackHole,
            EditorEffectType.robotVision,
            EditorEffectType.zoomBlur,
            EditorEffectType.spinBlur,
            EditorEffectType.speedLines,
            EditorEffectType.shockwave,
            EditorEffectType.subwoofer,
            EditorEffectType.slowZoom,
            EditorEffectType.endlessZoom,
            EditorEffectType.plasma,
            EditorEffectType.energyWave,
            EditorEffectType.smokeBurst,
            EditorEffectType.sparkler,
          ]),
        );
      });
    });

    group('withCenterPath', () {
      test('is kept and read back', () {
        final effect = swirl();

        expect(effect.centerPath, path);
        expect(
          EditorVideoEffect.fromMap(effect.toMap(), fallbackId: 'other'),
          effect,
        );
        expect(effect.withCenterPath(null).centerPath, isNull);
        expect(
          effect.withCenterPath(null).custom?.params,
          isNot(contains(EditorVideoEffect.centerPathParam)),
        );
      });

      test('is not kept by an effect without a centre to move', () {
        final rainbow = EditorVideoEffect.of(
          id: 'rainbow',
          type: EditorEffectType.rainbowCycle,
          intensity: 0.7,
        ).withCenterPath(path);

        expect(rainbow.centerPath, isNull);
        expect(
          rainbow.custom?.params,
          isNot(contains(EditorVideoEffect.centerPathParam)),
        );
      });
    });

    group('centerAt', () {
      test('follows the path while there is one', () {
        final center = swirl().centerAt(ms(500));

        expect(center.dx, closeTo(0.5, 1e-9));
        expect(center.dy, closeTo(0.4, 1e-9));
      });

      test('sits where its settings put it without one', () {
        final still = swirl()
            .withCenterPath(null)
            .withCenter(const Offset(0.3, 0.7));

        expect(still.centerAt(ms(500)), const Offset(0.3, 0.7));
      });
    });

    group('retimed', () {
      test('moves the path along with a moved effect', () {
        final moved = swirl().retimed(
          startTime: const Duration(seconds: 2),
          endTime: const Duration(seconds: 5),
        );

        expect(moved.centerPath, path);
      });

      test('keeps the path on its frames when the start is trimmed', () {
        final trimmed = swirl().retimed(
          startTime: ms(1500),
          endTime: const Duration(seconds: 4),
          keepsMaskOnFrames: true,
        );

        // The place at 2 s on the timeline is half a second from the new
        // start.
        expect(trimmed.centerPath?.points.last.time, ms(500));
        expect(trimmed.centerAt(Duration.zero), path.at(ms(500)));
      });
    });

    group('customVideoEffectRenderParams', () {
      test('hands the renderer where the centre is over its window instead '
          'of the path', () {
        final params = customVideoEffectRenderParams(
          swirl().custom!,
          plain,
          const [],
        )!;
        final centers =
            params[EditorVideoEffect.renderedCenterPathParam]! as List<double>;

        expect(params, isNot(contains(EditorVideoEffect.centerPathParam)));
        expect(
          params[EditorVideoEffect.centerPathStepParam],
          step.inMicroseconds,
        );
        // 3 s of window, a place every step up to and past its end.
        expect(centers, hasLength(2 * 182));
        expect(centers.take(2), [0.2, 0.2]);
        expect(centers[2 * 30], closeTo(0.5, 1e-3));
        expect(centers[2 * 30 + 1], closeTo(0.4, 1e-3));
        expect(centers.skip(centers.length - 2), [0.8, 0.6]);
      });

      test('lays the places out on the player when one maps the timeline', () {
        final params = customVideoEffectRenderParams(
          swirl().custom!,
          plain,
          const [],
          toPlayer: (editorTime) => editorTime * 2,
          fromPlayer: (playerTime) => playerTime ~/ 2,
        )!;
        final centers =
            params[EditorVideoEffect.renderedCenterPathParam]! as List<double>;

        // Twice as long on the player, so twice as many steps.
        expect(centers, hasLength(2 * 362));
        expect(centers[2 * 60], closeTo(0.5, 1e-3));
        expect(centers[2 * 60 + 1], closeTo(0.4, 1e-3));
      });

      test('leaves an effect whose centre stays put as it is', () {
        final still = swirl().withCenterPath(null).custom!;

        expect(
          customVideoEffectRenderParams(still, plain, const []),
          still.params,
        );
      });
    });
  });
}
