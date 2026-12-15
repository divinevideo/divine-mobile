// ABOUTME: Tests for TextEffectsControls: the look row, the outline and shadow
// ABOUTME: sliders and color rows, and what they report back.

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

import '../../helpers/scroll.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  const yellow = Color(0xFFFFF140);

  group(TextEffectsControls, () {
    late List<TextEffects> changes;

    setUp(() => changes = []);

    Future<void> pumpControls(
      WidgetTester tester, {
      TextEffects effects = TextEffects.none,
      bool showLook = false,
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
          home: Scaffold(
            body: SingleChildScrollView(
              child: TextEffectsControls(
                effects: effects,
                showLook: showLook,
                onChanged: changes.add,
              ),
            ),
          ),
        ),
      );
    }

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
              .widget<DivineSlider>(slider(l10n.videoEditorTextShadowStrength))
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

      testWidgets('picking a shadow color turns the shadow on', (tester) async {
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
    group('look', () {
      final neon = TextEffects.none.withLookType(TextLookType.neon);

      testWidgets('is left out unless asked for', (tester) async {
        await pumpControls(tester);

        expect(find.text(l10n.videoEditorTextLook), findsNothing);
        expect(find.text(l10n.videoEditorCaptionsPresetNeon), findsNothing);
      });

      testWidgets('shows every look and no strength without one', (
        tester,
      ) async {
        await pumpControls(tester, showLook: true);

        expect(find.text(l10n.videoEditorTextLook), findsOneWidget);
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
        await pumpControls(tester, showLook: true);

        await tester.tap(find.text(l10n.videoEditorCaptionsPresetNeon));
        await tester.pump();

        expect(changes, [neon]);
      });

      testWidgets('picking a look Divine draws reports it', (tester) async {
        await pumpControls(tester, showLook: true);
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

      testWidgets('picking none takes the look away', (tester) async {
        await pumpControls(tester, effects: neon, showLook: true);

        await tester.tap(find.text(l10n.videoEditorEffectNone));
        await tester.pump();

        expect(changes, [TextEffects.none]);
      });

      testWidgets('shows the strength and the color of a look', (
        tester,
      ) async {
        await pumpControls(
          tester,
          effects: neon.withLookIntensity(0.75),
          showLook: true,
        );

        expect(
          tester
              .widget<DivineSlider>(slider(l10n.videoEditorTextLookStrength))
              .value,
          0.75,
        );
        // The look's row, the outline's and the shadow's.
        expect(swatches(yellow), findsNWidgets(3));

        await tester.tap(swatches(yellow).first);
        await tester.pump();

        expect(changes, [neon.withLookIntensity(0.75).withLookColor(yellow)]);
      });

      testWidgets('offers no color for a look drawn in fixed colors', (
        tester,
      ) async {
        await pumpControls(
          tester,
          effects: TextEffects.none.withLookType(TextLookType.glitch),
          showLook: true,
        );

        expect(slider(l10n.videoEditorTextLookStrength), findsOneWidget);
        expect(swatches(yellow), findsNWidgets(2));
      });

      testWidgets('dragging the strength slider sets the strength', (
        tester,
      ) async {
        await pumpControls(tester, effects: neon, showLook: true);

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
        testWidgets('fits the names of the looks at text size $textScale', (
          tester,
        ) async {
          await pumpControls(tester, showLook: true, textScale: textScale);

          // A tile's name that does not fit overflows its column.
          expect(tester.takeException(), isNull);
          expect(find.text(l10n.videoEditorTextLookShine), findsOneWidget);
        });
      }

      testWidgets('reads each look by its name alone', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpControls(tester, showLook: true);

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

      testWidgets('reads the strength of a look once', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpControls(tester, effects: neon, showLook: true);

        // The slider carries the name; the title above it repeats it.
        expect(
          find.bySemanticsLabel(l10n.videoEditorTextLookStrength),
          findsOneWidget,
        );
        semantics.dispose();
      });
    });
  });
}
