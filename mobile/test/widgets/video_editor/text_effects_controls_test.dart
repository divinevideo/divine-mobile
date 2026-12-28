// ABOUTME: Tests for the look, outline and shadow controls of a text: what
// ABOUTME: they show, how they are labelled, and what they report back.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/text_effects.dart';
import 'package:openvine/models/video_editor/text_look_type.dart';
import 'package:openvine/widgets/video_editor/text_effects_controls.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_row.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show TextLayerEffectType;

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  const yellow = Color(0xFFFFF140);

  group('Text effect controls', () {
    late List<TextEffects> changes;

    setUp(() => changes = []);

    Future<void> pump(
      WidgetTester tester,
      Widget controls, {
      double textScale = 1,
    }) {
      return tester.pumpWidget(
        MaterialApp(
          theme: VineTheme.theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(body: SingleChildScrollView(child: controls)),
        ),
      );
    }

    Future<void> pumpControls(
      WidgetTester tester, {
      TextEffects effects = TextEffects.none,
    }) => pump(
      tester,
      TextEffectsControls(effects: effects, onChanged: changes.add),
    );

    Future<void> pumpLook(
      WidgetTester tester, {
      TextEffects effects = TextEffects.none,
      double textScale = 1,
    }) => pump(
      tester,
      TextLookControls(effects: effects, onChanged: changes.add),
      textScale: textScale,
    );

    Finder slider(String label) => find.byWidgetPredicate(
      (widget) => widget is DivineSlider && widget.semanticLabel == label,
    );

    /// The swatches for [color]: the outline row's first, the shadow's last.
    Finder swatches(Color color) => find.byWidgetPredicate(
      (widget) =>
          widget is VideoEditorColorTile &&
          !widget.isCustom &&
          widget.color == color,
    );

    group(TextEffectsControls, () {
      group('renders', () {
        testWidgets('an outline and a shadow section', (tester) async {
          await pumpControls(tester);

          expect(find.text(l10n.videoEditorTextOutline), findsOneWidget);
          expect(find.text(l10n.videoEditorTextShadow), findsOneWidget);
          expect(slider(l10n.videoEditorTextOutlineThickness), findsOneWidget);
          expect(slider(l10n.videoEditorTextShadowStrength), findsOneWidget);
        });

        testWidgets('each color row with every palette color', (tester) async {
          await pumpControls(tester);

          for (final color in VideoEditorConstants.colors) {
            expect(swatches(color), findsNWidgets(2), reason: '$color');
          }
        });

        testWidgets('the slider positions of the effects', (tester) async {
          await pumpControls(
            tester,
            effects: const TextEffects(
              outlineThickness: 0.25,
              shadowStrength: 0.75,
            ),
          );

          expect(
            tester
                .widget<DivineSlider>(
                  slider(l10n.videoEditorTextOutlineThickness),
                )
                .value,
            0.25,
          );
          expect(
            tester
                .widget<DivineSlider>(
                  slider(l10n.videoEditorTextShadowStrength),
                )
                .value,
            0.75,
          );
          expect(find.text('25'), findsOneWidget);
          expect(find.text('75'), findsOneWidget);
        });
      });

      group('interactions', () {
        testWidgets('dragging the outline slider sets the thickness', (
          tester,
        ) async {
          await pumpControls(tester);

          await tester.tap(slider(l10n.videoEditorTextOutlineThickness));
          await tester.pump();

          expect(changes, hasLength(1));
          expect(changes.single.outlineThickness, greaterThan(0));
          expect(changes.single.hasShadow, isFalse);
        });

        testWidgets('dragging the shadow slider sets the strength', (
          tester,
        ) async {
          await pumpControls(tester);

          await tester.tap(slider(l10n.videoEditorTextShadowStrength));
          await tester.pump();

          expect(changes, hasLength(1));
          expect(changes.single.shadowStrength, greaterThan(0));
          expect(changes.single.hasOutline, isFalse);
        });

        testWidgets('picking an outline color turns the outline on', (
          tester,
        ) async {
          await pumpControls(tester);

          await tester.tap(swatches(yellow).first);
          await tester.pump();

          expect(changes, [TextEffects.none.withOutlineColor(yellow)]);
        });

        testWidgets('picking a shadow color turns the shadow on', (
          tester,
        ) async {
          await pumpControls(tester);

          await tester.ensureVisible(swatches(yellow).last);
          await tester.tap(swatches(yellow).last);
          await tester.pump();

          expect(changes, [TextEffects.none.withShadowColor(yellow)]);
        });

        testWidgets('marks the colors in use as selected', (tester) async {
          await pumpControls(
            tester,
            effects: const TextEffects(
              outlineThickness: 0.5,
              outlineColor: yellow,
            ),
          );

          final outlineSwatch = tester.widget<VideoEditorColorTile>(
            swatches(yellow).first,
          );
          final shadowSwatch = tester.widget<VideoEditorColorTile>(
            swatches(yellow).last,
          );
          expect(outlineSwatch.selected, isTrue);
          expect(shadowSwatch.selected, isFalse);
        });
      });
    });

    group(TextLookControls, () {
      final neon = TextEffects.none.withLookType(TextLookType.neon);

      testWidgets('are not part of the caption controls', (tester) async {
        await pumpControls(tester);

        expect(find.text(l10n.videoEditorCaptionsPresetNeon), findsNothing);
      });

      testWidgets('show the looks in multiple rows and columns', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(375, 667)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pumpLook(tester);

        for (final name in [
          l10n.videoEditorEffectNone,
          l10n.videoEditorCaptionsPresetNeon,
          l10n.videoEditorEffectGlow,
          l10n.videoEditorTextLookBlock,
          l10n.videoEditorEffectRgbSplit,
          l10n.videoEditorEffectGlitch,
          l10n.videoEditorTextLookShine,
        ]) {
          expect(find.text(name), findsOneWidget, reason: name);
        }
        final none = tester.getCenter(find.text(l10n.videoEditorEffectNone));
        final neon = tester.getCenter(
          find.text(l10n.videoEditorCaptionsPresetNeon),
        );
        final shine = tester.getCenter(
          find.text(l10n.videoEditorTextLookShine),
        );
        expect(neon.dy, none.dy);
        expect(neon.dx, greaterThan(none.dx));
        expect(shine.dy, greaterThan(none.dy));
      });

      testWidgets('picking a look reports it', (tester) async {
        await pumpLook(tester);

        await tester.tap(find.text(l10n.videoEditorCaptionsPresetNeon));
        await tester.pump();

        expect(changes, [neon]);
      });

      testWidgets('picking a look Divine draws reports it', (tester) async {
        await pumpLook(tester);
        final wave = find.text(l10n.videoEditorEffectWave);
        await tester.tap(wave);
        await tester.pump();

        expect(changes.last.lookType, TextLookType.wave);
        expect(changes.last.look?.type, TextLayerEffectType.custom);
        expect(changes.last.look?.custom, isNotNull);
      });

      testWidgets('name each look Divine draws', (tester) async {
        final names = {
          TextLookType.hollow: l10n.videoEditorTextLookHollow,
          TextLookType.echo: l10n.videoEditorEffectEcho,
          TextLookType.chrome: l10n.videoEditorTextLookChrome,
          TextLookType.wave: l10n.videoEditorEffectWave,
          TextLookType.rainbow: l10n.videoEditorTextGradientRainbow,
          TextLookType.breathe: l10n.videoEditorTextLookBreathe,
          TextLookType.flicker: l10n.videoEditorEffectSettingFlicker,
          TextLookType.eclipse: l10n.videoEditorTextLookEclipse,
          TextLookType.hologram: l10n.videoEditorEffectHologram,
          TextLookType.fire: l10n.videoEditorTextLookOnFire,
          TextLookType.gold: l10n.videoEditorTextLookGold,
          TextLookType.fillUp: l10n.videoEditorTextLookFillUp,
          TextLookType.drip: l10n.videoEditorTextLookDrip,
          TextLookType.pixel: l10n.videoEditorTextLookPixel,
          TextLookType.comic: l10n.videoEditorEffectComic,
          TextLookType.vhs: l10n.videoEditorEffectVhs,
          TextLookType.jelly: l10n.videoEditorTextLookJelly,
          TextLookType.underwater: l10n.videoEditorVoiceEffectUnderwater,
          TextLookType.zoomTrail: l10n.videoEditorTextLookZoomTrail,
          TextLookType.snowedIn: l10n.videoEditorTextLookSnowedIn,
          TextLookType.dancing: l10n.videoEditorTextLookDancing,
          TextLookType.glass: l10n.videoEditorInfoStickerStyleGlass,
          TextLookType.marker: l10n.videoEditorCaptionsPresetHighlighter,
          TextLookType.scramble: l10n.videoEditorTextLookScramble,
          TextLookType.lava: l10n.videoEditorTextLookLava,
          TextLookType.codeRain: l10n.videoEditorTextLookCodeRain,
          TextLookType.laser: l10n.videoEditorEffectLaser,
          TextLookType.spotlight: l10n.videoEditorEffectSpotlight,
          TextLookType.splitFlap: l10n.videoEditorTextLookSplitFlap,
          TextLookType.earthquake: l10n.videoEditorTextLookEarthquake,
          TextLookType.shatter: l10n.videoEditorTextLookShatter,
          TextLookType.coinFlip: l10n.videoEditorTextLookCoinFlip,
          TextLookType.domino: l10n.videoEditorTextLookDomino,
          TextLookType.onStrings: l10n.videoEditorTextLookOnStrings,
          TextLookType.ransomNote: l10n.videoEditorTextLookRansomNote,
          TextLookType.magnifier: l10n.videoEditorTextLookMagnifier,
          TextLookType.leopard: l10n.videoEditorTextLookLeopard,
          TextLookType.discoBall: l10n.videoEditorTextLookDiscoBall,
          TextLookType.bricks: l10n.videoEditorEffectBricks,
          TextLookType.watercolor: l10n.videoEditorEffectWatercolor,
          TextLookType.sprayPaint: l10n.videoEditorTextLookSprayPaint,
          TextLookType.synthwave: l10n.videoEditorTextLookSynthwave,
          TextLookType.tumble: l10n.videoEditorTextLookTumble,
          TextLookType.blownAway: l10n.videoEditorTextLookBlownAway,
          TextLookType.googlyEyes: l10n.videoEditorTextLookGooglyEyes,
          TextLookType.littleLegs: l10n.videoEditorTextLookLittleLegs,
          TextLookType.redacted: l10n.videoEditorTextLookRedacted,
          TextLookType.clouds: l10n.videoEditorTextLookClouds,
          TextLookType.wordTiles: l10n.videoEditorTextLookWordTiles,
          TextLookType.sparkler: l10n.videoEditorTextLookSparkler,
          TextLookType.contourLines: l10n.videoEditorTextLookContourLines,
          TextLookType.slotMachine: l10n.videoEditorTextLookSlotMachine,
          TextLookType.popcorn: l10n.videoEditorTextLookPopcorn,
          TextLookType.whirlwind: l10n.videoEditorTextLookWhirlwind,
          TextLookType.parachutes: l10n.videoEditorTextLookParachutes,
        };
        expect(
          names.keys,
          TextLookType.values.where((look) => look.custom != null),
        );
        await pumpLook(tester);

        for (final MapEntry(key: type, value: name) in names.entries) {
          final tile = find.text(name);
          await tester.ensureVisible(tile);
          await tester.pump();
          await tester.tap(tile);
          await tester.pump();

          expect(changes.last.lookType, type, reason: name);
        }
      });

      testWidgets('mark the look in use as selected', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpLook(
          tester,
          effects: TextEffects.none.withLookType(TextLookType.wave),
        );
        final wave = find.text(l10n.videoEditorEffectWave);

        expect(
          tester.getSemantics(wave),
          isSemantics(
            label: l10n.videoEditorEffectWave,
            isSelected: true,
          ),
        );
        final rainbow = find.text(l10n.videoEditorTextGradientRainbow);
        expect(
          tester.getSemantics(rainbow),
          isSemantics(
            label: l10n.videoEditorTextGradientRainbow,
            isSelected: false,
          ),
        );
        semantics.dispose();
      });

      testWidgets('picking none takes the look away', (tester) async {
        await pumpLook(tester, effects: neon);

        await tester.tap(find.text(l10n.videoEditorEffectNone));
        await tester.pump();

        expect(changes, [TextEffects.none]);
      });

      for (final textScale in [1.3, 2.0]) {
        testWidgets('fit the names of the looks at text size $textScale', (
          tester,
        ) async {
          await pumpLook(tester, textScale: textScale);

          // A tile's name that does not fit overflows its column.
          expect(tester.takeException(), isNull);
          expect(find.text(l10n.videoEditorTextLookShine), findsOneWidget);
        });
      }

      testWidgets('read each look by its name alone', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpLook(tester);

        // The "Aa" sample only shows the look.
        expect(
          tester.getSemantics(find.text(l10n.videoEditorTextLookShine)),
          matchesSemantics(
            label: l10n.videoEditorTextLookShine,
            isButton: true,
            hasSelectedState: true,
            hasTapAction: true,
          ),
        );
        semantics.dispose();
      });
    });
  });
}
