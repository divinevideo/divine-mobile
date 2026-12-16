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
    show TextLayerEffect, TextLayerEffectType;

import '../../helpers/scroll.dart';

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

      testWidgets('show every look and no strength without one', (
        tester,
      ) async {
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
        expect(slider(l10n.videoEditorTextLookStrength), findsNothing);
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

        await scrollUntilTappable(
          tester,
          wave,
          200,
          scrollable: find.byType(Scrollable).first,
        );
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
        };
        await pumpLook(tester);

        for (final MapEntry(key: type, value: name) in names.entries) {
          final tile = find.text(name);
          await scrollUntilTappable(
            tester,
            tile,
            200,
            scrollable: find.byType(Scrollable).first,
          );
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
        await scrollUntilTappable(
          tester,
          wave,
          200,
          scrollable: find.byType(Scrollable).first,
        );

        expect(
          tester.getSemantics(wave),
          isSemantics(
            label: l10n.videoEditorEffectWave,
            isSelected: true,
          ),
        );
        final rainbow = find.text(l10n.videoEditorTextGradientRainbow);
        await scrollUntilTappable(
          tester,
          rainbow,
          200,
          scrollable: find.byType(Scrollable).first,
        );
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

      testWidgets('show the strength and the color of a look', (
        tester,
      ) async {
        await pumpLook(tester, effects: neon.withLookIntensity(0.75));

        // Named Strength beside the Effect tab, in full for screen readers.
        expect(find.text(l10n.videoEditorTextStrength), findsOneWidget);
        expect(
          tester
              .widget<DivineSlider>(slider(l10n.videoEditorTextLookStrength))
              .value,
          0.75,
        );
        expect(find.text('75'), findsOneWidget);
        expect(swatches(yellow), findsOneWidget);

        await tester.tap(swatches(yellow));
        await tester.pump();

        expect(changes, [neon.withLookIntensity(0.75).withLookColor(yellow)]);
      });

      testWidgets('offer no color for a look drawn in fixed colors', (
        tester,
      ) async {
        await pumpLook(
          tester,
          effects: TextEffects.none.withLookType(TextLookType.glitch),
        );

        expect(slider(l10n.videoEditorTextLookStrength), findsOneWidget);
        expect(find.byType(VideoEditorColorRow), findsNothing);
      });

      testWidgets('show no strength for a look they do not offer', (
        tester,
      ) async {
        // As a draft from a newer version with a look this one lacks loads.
        await pumpLook(
          tester,
          effects: const TextEffects(
            look: TextLayerEffect.custom('divine.not-offered'),
          ),
        );

        expect(slider(l10n.videoEditorTextLookStrength), findsNothing);
      });

      testWidgets('dragging the strength slider sets the strength', (
        tester,
      ) async {
        await pumpLook(tester, effects: neon);

        await tester.drag(
          slider(l10n.videoEditorTextLookStrength),
          const Offset(200, 0),
        );
        await tester.pump();

        expect(changes, isNotEmpty);
        expect(changes.last.look?.intensity, greaterThan(neon.lookIntensity));
        expect(changes.last.look?.type, TextLayerEffectType.neon);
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

      testWidgets('read the strength of a look once', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpLook(tester, effects: neon);

        // The slider carries the name; the label beside it is left out.
        expect(
          find.bySemanticsLabel(l10n.videoEditorTextLookStrength),
          findsOneWidget,
        );
        semantics.dispose();
      });
    });

    group(TextOutlineControls, () {
      testWidgets('name the slider Thickness, in full for screen readers', (
        tester,
      ) async {
        await pump(
          tester,
          TextOutlineControls(
            effects: TextEffects.none,
            onChanged: changes.add,
          ),
        );

        expect(find.text(l10n.videoEditorTextThickness), findsOneWidget);
        expect(slider(l10n.videoEditorTextOutlineThickness), findsOneWidget);
        expect(slider(l10n.videoEditorTextShadowStrength), findsNothing);
      });

      testWidgets('dragging the slider sets the thickness', (tester) async {
        await pump(
          tester,
          TextOutlineControls(
            effects: TextEffects.none,
            onChanged: changes.add,
          ),
        );

        await tester.tap(slider(l10n.videoEditorTextOutlineThickness));
        await tester.pump();

        expect(changes.single.outlineThickness, greaterThan(0));
      });
    });

    group(TextShadowControls, () {
      testWidgets('name the slider Strength, in full for screen readers', (
        tester,
      ) async {
        await pump(
          tester,
          TextShadowControls(effects: TextEffects.none, onChanged: changes.add),
        );

        expect(find.text(l10n.videoEditorTextStrength), findsOneWidget);
        expect(slider(l10n.videoEditorTextShadowStrength), findsOneWidget);
        expect(slider(l10n.videoEditorTextOutlineThickness), findsNothing);
      });

      testWidgets('picking a color turns the shadow on', (tester) async {
        await pump(
          tester,
          TextShadowControls(effects: TextEffects.none, onChanged: changes.add),
        );

        await tester.tap(swatches(yellow));
        await tester.pump();

        expect(changes, [TextEffects.none.withShadowColor(yellow)]);
      });
    });
  });
}
