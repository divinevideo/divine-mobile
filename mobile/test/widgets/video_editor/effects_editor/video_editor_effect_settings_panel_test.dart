import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoDatePicker, CupertinoDatePickerMode, DatePickerDateOrder;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/blocs/video_editor/audio_visualizer/video_editor_audio_visualizer_cubit.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/date_stamp.dart';
import 'package:openvine/models/video_editor/drops_effect_settings.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_center_path.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';
import 'package:openvine/models/video_editor/effect_sound_band.dart';
import 'package:openvine/models/video_editor/hit_timing_settings.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effect_settings_panel.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_row.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show EmojiEditor;
import 'package:pro_video_editor/pro_video_editor.dart'
    show EditorVideo, VideoEffectParams, VideoEffectType;

import '../../../helpers/scroll.dart';
import '../../../helpers/text_lines.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(VideoEditorEffectSettingsPanel, () {
    late VideoEditorEffectsCubit cubit;
    late VideoEditorAudioVisualizerCubit visualizer;

    setUp(() {
      cubit = VideoEditorEffectsCubit(createSeed: () => 42)..startEditing();
      visualizer = VideoEditorAudioVisualizerCubit();
    });

    tearDown(() async {
      await cubit.close();
      await visualizer.close();
    });

    Widget buildWidget({double height = 320, Locale? locale}) {
      return MaterialApp(
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MultiBlocProvider(
            providers: [
              BlocProvider<VideoEditorEffectsCubit>.value(value: cubit),
              BlocProvider<VideoEditorAudioVisualizerCubit>.value(
                value: visualizer,
              ),
            ],
            child: Align(
              alignment: .bottomCenter,
              child: SizedBox(
                height: height,
                child: const VideoEditorEffectSettingsPanel(),
              ),
            ),
          ),
        ),
      );
    }

    Future<void> pumpPanel(WidgetTester tester, EditorEffectType type) async {
      cubit
        ..selectType(type)
        ..setSettingsOpen(open: true);
      await tester.pumpWidget(buildWidget());
      await tester.pumpAndSettle();
    }

    group('header', () {
      testWidgets('names the effect, and goes back to the picker', (
        tester,
      ) async {
        await pumpPanel(tester, EditorEffectType.shockwave);

        expect(
          find.text(
            l10n.videoEditorEffectSettingsTitle(
              l10n.videoEditorEffectShockwave,
            ),
          ),
          findsOneWidget,
        );
        await tester.tap(find.bySemanticsLabel(l10n.commonBack));
        await tester.pump();

        expect(cubit.state.isSettingsOpen, isFalse);
      });
    });

    group('follow the sound', () {
      testWidgets('shows for an effect that can follow the sound, and makes '
          'it follow the bass', (tester) async {
        await pumpPanel(tester, EditorEffectType.introFade);
        expect(find.text(l10n.videoEditorEffectsFollowSound), findsNothing);

        cubit.selectType(EditorEffectType.tealOrange);
        await tester.pumpAndSettle();
        expect(find.text(l10n.videoEditorEffectsFollowSound), findsOneWidget);
        await tester.tap(
          find.bySemanticsLabel(
            '${l10n.videoEditorEffectsFollowSound}: '
            '${l10n.videoEditorEffectsFollowSoundBass}',
          ),
        );
        await tester.pumpAndSettle();

        expect(cubit.state.selection?.soundBand, EffectSoundBand.bass);
      });

      testWidgets('turns it off again', (tester) async {
        cubit
          ..selectType(EditorEffectType.tealOrange)
          ..setSoundBand(EffectSoundBand.highs);
        await pumpPanel(tester, EditorEffectType.tealOrange);
        await tester.tap(
          find.bySemanticsLabel(
            '${l10n.videoEditorEffectsFollowSound}: '
            '${l10n.videoEditorEffectsFollowSoundOff}',
          ),
        );
        await tester.pumpAndSettle();

        expect(cubit.state.selection?.soundBand, isNull);
      });

      testWidgets('says when nothing in the video makes a sound', (
        tester,
      ) async {
        visualizer
          ..syncSources(sounds: const [], clips: const [])
          ..setNeededByEffects(isNeeded: true);
        cubit
          ..selectType(EditorEffectType.tealOrange)
          ..setSoundBand(EffectSoundBand.whole);
        await pumpPanel(tester, EditorEffectType.tealOrange);

        expect(find.text(l10n.videoEditorEffectsOnBeatNoSound), findsOneWidget);
      });

      testWidgets('says nothing about the sound while the effect keeps its '
          'intensity', (tester) async {
        visualizer
          ..syncSources(sounds: const [], clips: const [])
          ..setNeededByEffects(isNeeded: true);
        await pumpPanel(tester, EditorEffectType.tealOrange);

        expect(find.text(l10n.videoEditorEffectsOnBeatNoSound), findsNothing);
      });
    });

    group('on the beat', () {
      testWidgets('shows for an effect that can fire on the beat, and turns '
          'it on', (tester) async {
        await pumpPanel(tester, EditorEffectType.drops);
        expect(find.text(l10n.videoEditorEffectsOnBeat), findsNothing);

        cubit.selectType(
          const EditorEffectType.builtIn(VideoEffectType.zoomPulse),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorEffectsOnBeat));
        await tester.pumpAndSettle();

        expect(cubit.state.selectionOnBeat, isTrue);
      });

      testWidgets('says when nothing in the video makes a sound', (
        tester,
      ) async {
        cubit
          ..syncBeatSource(sounds: const [], clips: const [])
          ..setOnBeat(onBeat: true);
        await pumpPanel(
          tester,
          const EditorEffectType.builtIn(VideoEffectType.strobe),
        );

        expect(find.text(l10n.videoEditorEffectsOnBeatNoSound), findsOneWidget);
      });

      testWidgets('hides the length of a negative flash on the beat and keeps '
          'it for when the beat is turned off', (tester) async {
        await pumpPanel(
          tester,
          const EditorEffectType.builtIn(VideoEffectType.negativeFlash),
        );
        cubit.setSetting(VideoEffectParams.length, 1.55);
        await tester.pump();
        final length = find.text(l10n.videoEditorEffectSettingLength);
        expect(length, findsOneWidget);

        await tester.tap(find.text(l10n.videoEditorEffectsOnBeat));
        await tester.pumpAndSettle();

        expect(length, findsNothing);
        expect(
          cubit.state.selection!.effect!.params[VideoEffectParams.length],
          1.55,
        );
        await tester.tap(find.text(l10n.videoEditorEffectsOnBeat));
        await tester.pumpAndSettle();

        expect(length, findsOneWidget);
        expect(
          cubit.state.selection!.effect!.params[VideoEffectParams.length],
          1.55,
        );
      });

      for (final type in [
        VideoEffectType.glitch,
        VideoEffectType.blockGlitch,
      ]) {
        testWidgets('hides $type frequency when the beat sets it', (
          tester,
        ) async {
          await pumpPanel(tester, EditorEffectType.builtIn(type));
          final frequency = find.text(l10n.videoEditorEffectSettingFrequency);
          expect(frequency, findsOneWidget);

          await tester.tap(find.text(l10n.videoEditorEffectsOnBeat));
          await tester.pumpAndSettle();

          expect(frequency, findsNothing);
        });
      }
    });

    group('hit timing', () {
      testWidgets('shows for the effects that hit, starting at their '
          'own timing', (tester) async {
        await pumpPanel(
          tester,
          const EditorEffectType.builtIn(VideoEffectType.zoomPulse),
        );
        expect(find.text(l10n.videoEditorEffectHitDuration), findsNothing);

        cubit.selectType(EditorEffectType.plasma);
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoEditorEffectTimingTitle), findsOneWidget);
        expect(
          tester.getSemantics(
            find.bySemanticsLabel(l10n.videoEditorEffectHitDuration),
          ),
          isSemantics(
            label: l10n.videoEditorEffectHitDuration,
            isSlider: true,
            value: l10n.videoEditorEffectSeconds('0.8'),
          ),
        );
        expect(find.text(l10n.videoEditorEffectHitRepeat), findsOneWidget);
        expect(find.text(l10n.videoEditorEffectHitInterval), findsOneWidget);
      });

      testWidgets('a longer duration slows the hit down, and resetting the '
          'timing puts it back', (tester) async {
        await pumpPanel(tester, EditorEffectType.shockwave);

        await tester.drag(
          find.bySemanticsLabel(l10n.videoEditorEffectHitDuration),
          const Offset(800, 0),
        );
        await tester.pumpAndSettle();

        expect(
          cubit.state.selection?.custom?.params[HitTimingSettings.hitParam],
          HitTimingSettings.maxDuration.inMicroseconds,
        );

        final reset = find.text(l10n.videoEditorEffectTimingReset);
        await scrollUntilTappable(tester, reset, 50);
        await tester.tap(reset);
        await tester.pump();

        expect(
          cubit.state.selectedSettings[HitTimingSettings.hitParam],
          EditorEffectType.shockwave.hitTiming!.duration.inMicroseconds,
        );
      });

      testWidgets('turning repeat off hits once and hides the interval', (
        tester,
      ) async {
        await pumpPanel(tester, EditorEffectType.subwoofer);

        final repeat = find.text(l10n.videoEditorEffectHitRepeat);
        await scrollUntilTappable(tester, repeat, 50);
        await tester.tap(repeat);
        await tester.pumpAndSettle();

        expect(
          cubit.state.selectedSettings[HitTimingSettings.repeatParam],
          isFalse,
        );
        expect(find.text(l10n.videoEditorEffectHitOnce), findsOneWidget);
        expect(find.text(l10n.videoEditorEffectHitInterval), findsNothing);
      });

      testWidgets('on the beat, leaves out repeat and the interval', (
        tester,
      ) async {
        cubit.setOnBeat(onBeat: true);
        await pumpPanel(tester, EditorEffectType.shockwave);

        expect(find.text(l10n.videoEditorEffectHitDuration), findsOneWidget);
        expect(find.text(l10n.videoEditorEffectHitRepeat), findsNothing);
        expect(find.text(l10n.videoEditorEffectHitInterval), findsNothing);
      });

      testWidgets('resets repeat timing while it is hidden on the beat', (
        tester,
      ) async {
        await pumpPanel(tester, EditorEffectType.shockwave);
        await tester.tap(find.text(l10n.videoEditorEffectHitRepeat));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorEffectsOnBeat));
        await tester.pumpAndSettle();

        final reset = find.text(l10n.videoEditorEffectTimingReset);
        await scrollUntilTappable(tester, reset, 50);
        await tester.tap(reset);
        await tester.pumpAndSettle();

        expect(cubit.state.selectionOnBeat, isTrue);
        expect(
          cubit.state.selectedSettings[HitTimingSettings.repeatParam],
          isTrue,
        );
      });
    });

    group('follows an object', () {
      Future<void> pumpFollowing(WidgetTester tester) async {
        final swirl =
            EditorVideoEffect.of(
              id: 'swirl',
              type: EditorEffectType.swirl,
              intensity: 0.6,
              startTime: const Duration(seconds: 1),
              endTime: const Duration(seconds: 3),
            ).withCenterPath(
              EffectCenterPath(const [
                (time: Duration.zero, center: Offset(0.2, 0.2)),
                (time: Duration(seconds: 1), center: Offset(0.8, 0.6)),
              ]),
            );
        cubit
          ..syncApplied([swirl])
          ..startEditing(effectId: 'swirl')
          ..setSettingsOpen(open: true);
        await tester.pumpWidget(buildWidget(height: 600));
        await tester.pumpAndSettle();
      }

      testWidgets('says so in place of where the centre sits', (tester) async {
        await pumpFollowing(tester);

        expect(find.text(l10n.videoEditorEffectFollowsFramed), findsOneWidget);
        expect(
          find.bySemanticsLabel(l10n.videoEditorEffectHitHorizontal),
          findsNothing,
        );
      });

      testWidgets('stops following, and offers where the centre sits again', (
        tester,
      ) async {
        await pumpFollowing(tester);

        await tester.tap(find.text(l10n.videoEditorEffectStopFollowing));
        await tester.pumpAndSettle();

        expect(cubit.state.selectionCenterPath, isNull);
        expect(find.text(l10n.videoEditorEffectFollowsFramed), findsNothing);
        expect(
          find.bySemanticsLabel(l10n.videoEditorEffectHitHorizontal),
          findsOneWidget,
        );
      });

      testWidgets('says nothing for an effect that follows nothing', (
        tester,
      ) async {
        await pumpPanel(tester, EditorEffectType.swirl);

        expect(find.text(l10n.videoEditorEffectFollowsFramed), findsNothing);
      });
    });

    group('hit look', () {
      testWidgets("picks a blast's colour and where it hits", (tester) async {
        await pumpPanel(tester, EditorEffectType.energyWave);
        // The panel scrolls, and so does the colour row in it.
        final panel = find.byType(Scrollable).first;
        final palette = find.descendant(
          of: find.byType(VideoEditorColorRow),
          matching: find.byType(VideoEditorColorTile),
        );
        await scrollUntilTappable(tester, palette.at(1), 50, scrollable: panel);
        await tester.tap(palette.at(1));
        await tester.pumpAndSettle();
        final horizontal = find.bySemanticsLabel(
          l10n.videoEditorEffectHitHorizontal,
        );
        await scrollUntilTappable(tester, horizontal, 50, scrollable: panel);
        await tester.drag(horizontal, const Offset(800, 0));
        await tester.pumpAndSettle();

        final params = cubit.state.selection!.custom!.params;
        expect(params[EffectSettingKeys.centerX], 1);
        expect(
          params[EffectSettingKeys.color],
          VideoEditorConstants.colors.first.toARGB32(),
        );
      });

      testWidgets('offers the subwoofer a size and no colour, zoom punch or '
          'fringes', (tester) async {
        await pumpPanel(tester, EditorEffectType.subwoofer);

        expect(find.byType(VideoEditorColorRow), findsNothing);
        expect(find.text(l10n.videoEditorDropsSizeLabel), findsOneWidget);
        expect(find.text(l10n.videoEditorEffectHitReach), findsNothing);
        expect(find.text(l10n.videoEditorEffectHitPunch), findsNothing);
        expect(find.text(l10n.videoEditorDropsFringesLabel), findsNothing);
      });

      testWidgets('offers the shockwave its fringes, and puts the look back', (
        tester,
      ) async {
        cubit
          ..selectType(EditorEffectType.shockwave)
          ..setSetting(EffectSettingKeys.shake, 2)
          ..setSetting(EffectSettingKeys.fringe, 0);
        await pumpPanel(tester, EditorEffectType.shockwave);
        final reset = find.text(l10n.videoEditorEffectLookReset);

        expect(find.text(l10n.videoEditorDropsFringesLabel), findsOneWidget);
        await scrollUntilTappable(tester, reset, 50);
        await tester.tap(reset);
        await tester.pump();

        expect(cubit.state.settingValues, isEmpty);
      });
    });

    group('choices', () {
      testWidgets('turn the swirl the other way', (tester) async {
        await pumpPanel(tester, EditorEffectType.swirl);
        final anticlockwise = find.text(
          l10n.videoEditorEffectSettingAnticlockwise,
        );

        await scrollUntilTappable(tester, anticlockwise, 50);
        await tester.tap(anticlockwise);
        await tester.pump();

        expect(
          cubit.state.selection?.custom?.params[EffectSettingKeys.direction],
          -1,
        );
        expect(
          tester.getSemantics(
            find.bySemanticsLabel(
              '${l10n.videoEditorEffectSettingDirection}: '
              '${l10n.videoEditorEffectSettingAnticlockwise}',
            ),
          ),
          isSemantics(isSelected: true, isButton: true),
        );
      });
    });

    group('circle shape', () {
      testWidgets('offers the mask shapes and opens the circle in the one '
          'picked', (tester) async {
        await pumpPanel(tester, EditorEffectType.outroCircle);
        for (final label in [
          l10n.videoEditorShapeMaskCircle,
          l10n.videoEditorShapeMaskHeart,
          l10n.videoEditorShapeMaskStar,
          l10n.videoEditorShapeMaskTriangle,
          l10n.videoEditorShapeMaskDiamond,
          l10n.videoEditorShapeMaskHexagon,
        ]) {
          expect(find.text(label), findsOneWidget, reason: label);
        }
        final heart = find.text(l10n.videoEditorShapeMaskHeart);

        await scrollUntilTappable(tester, heart, 50);
        await tester.tap(heart);
        await tester.pump();

        expect(
          cubit.state.selection?.custom?.params[EffectSettingKeys.iris],
          IrisShape.heart.index,
        );
        expect(
          tester.getSemantics(
            find.bySemanticsLabel(
              '${l10n.videoEditorEffectSettingShape}: '
              '${l10n.videoEditorShapeMaskHeart}',
            ),
          ),
          isSemantics(isSelected: true, isButton: true),
        );
      });
    });

    group('movement', () {
      testWidgets('offers a tunnel its speed, except on the beat, and which '
          'way it zooms', (tester) async {
        await pumpPanel(tester, EditorEffectType.tunnel);
        expect(find.text(l10n.videoEditorEffectMotionTitle), findsOneWidget);
        expect(find.text(l10n.videoEditorDropsSpeedLabel), findsOneWidget);

        cubit.setOnBeat(onBeat: true);
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoEditorDropsSpeedLabel), findsNothing);
        expect(find.text(l10n.videoEditorEffectSettingZoomOut), findsOneWidget);
      });
    });

    group('angles', () {
      testWidgets('read out in degrees', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpPanel(tester, EditorEffectType.flutedGlass);
        final angle = find.bySemanticsLabel(l10n.videoEditorEffectSettingAngle);

        await scrollUntilTappable(tester, angle, 50);
        await tester.drag(angle, const Offset(800, 0));
        await tester.pumpAndSettle();

        expect(
          tester.getSemantics(angle),
          isSemantics(
            label: l10n.videoEditorEffectSettingAngle,
            isSlider: true,
            value: '180°',
          ),
        );
        expect(cubit.state.selectedSettings[EffectSettingKeys.angle], 180.0);
        semantics.dispose();
      });
    });

    group('date stamp', () {
      setUp(() async {
        await cubit.close();
        cubit =
            VideoEditorEffectsCubit(
                dateStampLayout: DateStampLayout.dayMonthYearDots,
              )
              ..syncBeatSource(
                sounds: const [],
                clips: [
                  DivineVideoClip(
                    id: 'clip',
                    video: EditorVideo.file(
                      '${Directory.systemTemp.path}/clip.mp4',
                    ),
                    duration: const Duration(seconds: 3),
                    recordedAt: DateTime(1998, 12, 24, 18, 30, 15),
                    targetAspectRatio: model.AspectRatio.vertical,
                    originalAspectRatio: 9 / 16,
                  ),
                ],
              )
              ..startEditing();
      });

      CupertinoDatePicker wheel(WidgetTester tester) =>
          tester.widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker));

      // The date wheel scrolls too; the panel is the outermost scrollable.
      final panel = find.byType(Scrollable).first;

      testWidgets('starts at the day the video was recorded, in the order '
          'the stamp writes it', (tester) async {
        await pumpPanel(tester, EditorEffectType.camcorder);

        expect(
          find.text(l10n.videoEditorEffectSettingRecLight),
          findsOneWidget,
        );
        expect(
          find.text(l10n.videoEditorEffectSettingDateStamp),
          findsOneWidget,
        );
        expect(find.text(l10n.videoEditorEffectSettingDate), findsOneWidget);
        expect(wheel(tester).initialDateTime, DateTime(1998, 12, 24));
        expect(wheel(tester).dateOrder, DatePickerDateOrder.dmy);
      });

      testWidgets('shows the day in every format, and stores the one '
          'tapped', (tester) async {
        await pumpPanel(tester, EditorEffectType.camcorder);
        for (final sample in [
          '24.12.1998',
          '24/12/1998',
          '24-12-1998',
          '1998/12/24',
          '1998.12.24',
          '1998-12-24',
        ]) {
          expect(find.text(sample), findsOneWidget, reason: sample);
        }
        final us = find.text('12/24/1998');

        await scrollUntilTappable(tester, us, 50, scrollable: panel);
        await tester.tap(us);
        await tester.pump();

        expect(
          cubit.state.selection?.custom?.params[EffectSettingKeys.dateFormat],
          DateStampLayout.monthDayYearSlashes.index,
        );
        expect(wheel(tester).dateOrder, DatePickerDateOrder.mdy);
        expect(
          tester.getSemantics(
            find.bySemanticsLabel(
              '${l10n.videoEditorEffectSettingDateFormat}: 12/24/1998',
            ),
          ),
          isSemantics(isSelected: true, isButton: true),
        );
      });

      testWidgets('stores the day turned to, and starts the wheel over at '
          'the recording day on a reset', (tester) async {
        await pumpPanel(tester, EditorEffectType.camcorder);
        final turned = tester.state(find.byType(CupertinoDatePicker));

        wheel(tester).onDateTimeChanged(DateTime(2001, 1, 2));
        await tester.pumpAndSettle();

        expect(
          cubit.state.selection?.custom?.params[EffectSettingKeys.date],
          20010102,
        );
        expect(find.text('02.01.2001'), findsOneWidget);
        // Turning the wheel does not start it over.
        expect(
          tester.state(find.byType(CupertinoDatePicker)),
          same(turned),
        );

        final reset = find.text(l10n.videoEditorEffectLookReset);
        await scrollUntilTappable(tester, reset, 50, scrollable: panel);
        await tester.tap(reset);
        await tester.pumpAndSettle();

        expect(
          cubit.state.selection?.custom?.params[EffectSettingKeys.date],
          19981224,
        );
        expect(
          tester.state(find.byType(CupertinoDatePicker)),
          isNot(same(turned)),
        );
        expect(wheel(tester).initialDateTime, DateTime(1998, 12, 24));
      });

      testWidgets("starts the security cam's clock at the time the video was "
          'recorded, and stores the time turned to', (tester) async {
        await pumpPanel(tester, EditorEffectType.cctv);
        CupertinoDatePicker clock() => tester.widget<CupertinoDatePicker>(
          find.byWidgetPredicate(
            (widget) =>
                widget is CupertinoDatePicker &&
                widget.mode == CupertinoDatePickerMode.time,
          ),
        );

        expect(find.text(l10n.videoEditorEffectSettingTime), findsOneWidget);
        expect(clock().initialDateTime, DateTime(2000, 1, 1, 18, 30));
        expect(clock().use24hFormat, isTrue);

        clock().onDateTimeChanged(DateTime(2000, 1, 1, 7, 5));
        await tester.pumpAndSettle();

        // The seconds the clock started at stay, as the wheel has none.
        expect(
          cubit.state.selection?.custom?.params[EffectSettingKeys.time],
          7 * 3600 + 5 * 60 + 15,
        );
      });

      testWidgets('hides the day and its format while the stamp is off', (
        tester,
      ) async {
        await pumpPanel(tester, EditorEffectType.camcorder);
        final stamp = find.text(l10n.videoEditorEffectSettingDateStamp);

        await scrollUntilTappable(tester, stamp, 50, scrollable: panel);
        await tester.tap(stamp);
        await tester.pump();

        expect(
          cubit.state.selection?.custom?.params[EffectSettingKeys.stamp],
          isFalse,
        );
        expect(find.byType(CupertinoDatePicker), findsNothing);
        expect(find.text('24.12.1998'), findsNothing);
      });

      testWidgets('offers the handheld screen its pixels, its grid and its '
          'two shades', (tester) async {
        await pumpPanel(tester, EditorEffectType.handheld);

        for (final label in [
          l10n.videoEditorEffectSettingPixelSize,
          l10n.videoEditorEffectSettingGrid,
          l10n.videoEditorEffectSettingLightShade,
          l10n.videoEditorEffectSettingDarkShade,
        ]) {
          await scrollUntilTappable(
            tester,
            find.text(label),
            50,
            scrollable: panel,
          );
          expect(find.text(label), findsOneWidget, reason: label);
        }
        expect(find.byType(VideoEditorColorRow), findsNWidgets(2));
      });
    });

    group('emoji rain', () {
      setUp(() async {
        await cubit.close();
        cubit = VideoEditorEffectsCubit(
          drawEmoji: (emoji) async => 'picture of $emoji',
        )..startEditing();
      });

      Finder chip(String emoji) => find.bySemanticsLabel(
        '${l10n.videoEditorEffectSettingEmoji}: $emoji',
      );

      testWidgets('picks an emoji from its row, with the picture drawn of it', (
        tester,
      ) async {
        await pumpPanel(tester, EditorEffectType.emojiRain);
        expect(
          tester
              .getSemantics(chip(EffectEmojiSetting.defaultEmoji))
              .flagsCollection
              .isSelected,
          Tristate.isTrue,
        );

        await tester.tap(chip('🍕'));
        await tester.pumpAndSettle();

        expect(cubit.state.settingValues[EffectSettingKeys.emoji], {
          'text': '🍕',
          'image': 'picture of 🍕',
        });
        expect(
          tester.getSemantics(chip('🍕')).flagsCollection.isSelected,
          Tristate.isTrue,
        );
      });

      testWidgets('shows an emoji picked from the full picker first in its '
          'row', (tester) async {
        await pumpPanel(tester, EditorEffectType.emojiRain);
        expect(chip('🦄'), findsNothing);

        await cubit.pickEmoji(EffectSettingKeys.emoji, '🦄');
        await tester.pumpAndSettle();

        final row = [
          for (final emoji in ['🦄', EffectEmojiSetting.defaultEmoji])
            tester.getRect(chip(emoji)).left,
        ];
        expect(row.first, lessThan(row.last));
      });

      testWidgets('opens the full emoji picker from the end of its row', (
        tester,
      ) async {
        await pumpPanel(tester, EditorEffectType.emojiRain);

        final more = find.bySemanticsLabel(
          l10n.videoEditorEffectSettingMoreEmoji,
        );
        await scrollUntilTappable(
          tester,
          more,
          50,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(more);
        await tester.pumpAndSettle();

        expect(find.byType(EmojiEditor), findsOneWidget);
      });
    });

    group('colour splash', () {
      Future<void> openCustomColor(WidgetTester tester) async {
        final custom = find
            .descendant(
              of: find.byType(VideoEditorColorRow),
              matching: find.byType(VideoEditorColorTile),
            )
            .first;
        await scrollUntilTappable(
          tester,
          custom,
          50,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(custom);
        await tester.pumpAndSettle();
      }

      Future<void> closeSheet(WidgetTester tester) async {
        Navigator.of(
          tester.element(find.byType(VideoEditorEffectSettingsPanel)),
        ).pop();
        await tester.pumpAndSettle();
      }

      testWidgets('offers its colour, range and softness', (tester) async {
        await pumpPanel(tester, EditorEffectType.colorSplash);

        expect(find.byType(VideoEditorColorRow), findsOneWidget);
        for (final label in [
          l10n.videoEditorTuneColor,
          l10n.videoEditorEffectSettingRange,
          l10n.videoEditorEffectSettingSoftness,
        ]) {
          await scrollUntilTappable(
            tester,
            find.text(label),
            50,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text(label), findsOneWidget, reason: label);
        }
        expect(find.text('15°'), findsOneWidget);
        expect(find.text('10°'), findsOneWidget);
      });

      testWidgets('leaves the effect out of the preview while its Pick '
          'color sheet is open, so the eyedropper picks off the '
          'picture', (tester) async {
        await pumpPanel(tester, EditorEffectType.colorSplash);
        expect(
          [for (final e in cubit.state.previewCustomEffects) e.id],
          [colorSplashVideoEffectId],
        );

        await openCustomColor(tester);
        expect(cubit.state.isPickingFromPicture, isTrue);
        expect(cubit.state.previewCustomEffects, isEmpty);

        await closeSheet(tester);
        expect(cubit.state.isPickingFromPicture, isFalse);
        expect(
          [for (final e in cubit.state.previewCustomEffects) e.id],
          [colorSplashVideoEffectId],
        );
      });

      testWidgets("keeps another effect's colour in the preview while it is "
          'picked', (tester) async {
        await pumpPanel(tester, EditorEffectType.riso);

        await openCustomColor(tester);
        expect(cubit.state.isPickingFromPicture, isFalse);
        expect(
          [for (final e in cubit.state.previewCustomEffects) e.id],
          [risoVideoEffectId],
        );
        await closeSheet(tester);
      });
    });

    group('drops', () {
      testWidgets('sliders change the drops', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpPanel(tester, EditorEffectType.drops);
        // A count, not a share of the range.
        expect(
          tester.getSemantics(
            find.bySemanticsLabel(l10n.videoEditorDropsCountLabel),
          ),
          isSemantics(
            label: l10n.videoEditorDropsCountLabel,
            isSlider: true,
            value: '${DropsEffectSettings.defaultCount}',
          ),
        );

        await tester.drag(
          find.bySemanticsLabel(l10n.videoEditorDropsCountLabel),
          const Offset(800, 0),
        );
        await tester.pumpAndSettle();

        expect(
          DropsEffectSettings.fromParams(cubit.state.selectedSettings),
          const DropsEffectSettings(count: DropsEffectSettings.maxCount),
        );
        semantics.dispose();
      });

      testWidgets('shuffle gives the drops a new arrangement', (tester) async {
        await pumpPanel(tester, EditorEffectType.drops);
        final shuffle = find.text(l10n.videoEditorDropsShuffle);

        await scrollUntilTappable(tester, shuffle, 50);
        await tester.tap(shuffle);
        await tester.pump();

        expect(
          cubit.state.selectedSettings[DropsEffectSettings.seedParam],
          42,
        );
      });

      testWidgets('keeps its labels whole at a large text size', (
        tester,
      ) async {
        final de = lookupAppLocalizations(const Locale('de'));
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        cubit
          ..selectType(EditorEffectType.drops)
          ..setSettingsOpen(open: true);
        await tester.pumpWidget(buildWidget(locale: const Locale('de')));
        await tester.pumpAndSettle();

        final fringes = find.text(de.videoEditorDropsFringesLabel);
        await scrollUntilTappable(tester, fringes, 50);

        expect(wordsSplitAcrossLines(tester, fringes), isEmpty);
        expect(tester.takeException(), isNull);
      });
    });
  });
}
