// ABOUTME: Tests for TextEffectsPreviewText: only the fill takes the
// ABOUTME: highlight color or the gradient; outline and shadow keep theirs;
// ABOUTME: a look shows at its still frame.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/text_effects.dart';
import 'package:openvine/models/video_editor/text_look_type.dart';
import 'package:openvine/widgets/video_editor/text_effects_preview_text.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show TextGradient;

void main() {
  group(TextEffectsPreviewText, () {
    const highlightColor = Color(0xFF27C58B);
    const style = TextStyle(fontSize: 20, color: Color(0xFFFFFFFF));

    Future<void> pump(WidgetTester tester, {required TextEffects effects}) {
      return tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Center(
            child: TextEffectsPreviewText(
              'Do It For',
              style: style,
              effects: effects,
              highlightRange: const TextRange(start: 3, end: 5),
              highlightColor: highlightColor,
            ),
          ),
        ),
      );
    }

    /// The part of [text] drawn in [highlightColor], or `null` for none.
    String? litText(Text text) {
      String? lit;
      text.textSpan?.visitChildren((span) {
        if (span is TextSpan && span.style?.color == highlightColor) {
          lit = span.text;
          return false;
        }
        return true;
      });
      return lit;
    }

    /// [litText] of every rendered pass, bottom first.
    List<String?> litPerPass(WidgetTester tester) =>
        tester.widgetList<Text>(find.byType(Text)).map(litText).toList();

    testWidgets('fills the highlighted range in the highlight color', (
      tester,
    ) async {
      await pump(tester, effects: TextEffects.none);

      expect(litPerPass(tester), ['It']);
    });

    testWidgets('leaves the outline pass unlit', (tester) async {
      await pump(tester, effects: const TextEffects(outlineThickness: 0.5));

      // The stroke pass first, then the fill pass on top.
      expect(litPerPass(tester), [null, 'It']);
    });

    group('gradient', () {
      const gradient = TextGradient(
        colors: [Color(0xFF34BBF1), Color(0xFF8568FF)],
      );

      Future<void> pumpGradient(
        WidgetTester tester, {
        required TextEffects effects,
      }) {
        return tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Center(
              child: TextEffectsPreviewText(
                'Do It For',
                style: style,
                effects: effects,
                gradient: gradient,
              ),
            ),
          ),
        );
      }

      /// The shadows of the passes drawn through the gradient, and of the
      /// passes drawn outside it.
      ({List<Shadow> filled, List<Shadow> outside}) shadowsByPass(
        WidgetTester tester,
      ) {
        final filled = find.descendant(
          of: find.byType(ShaderMask),
          matching: find.byType(Text),
        );
        final outside = find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              !filled.evaluate().any((element) => element.widget == widget),
        );
        List<Shadow> shadows(Finder finder) => [
          for (final text in tester.widgetList<Text>(finder))
            ...?text.style?.shadows,
        ];
        return (filled: shadows(filled), outside: shadows(outside));
      }

      testWidgets('leaves the shadow out of the gradient', (tester) async {
        await pumpGradient(
          tester,
          effects: const TextEffects(shadowStrength: 0.5),
        );

        final shadows = shadowsByPass(tester);
        expect(find.byType(ShaderMask), findsOneWidget);
        expect(shadows.filled, isEmpty);
        expect(shadows.outside, isNotEmpty);
      });

      testWidgets('leaves the outline out of the gradient', (tester) async {
        await pumpGradient(
          tester,
          effects: const TextEffects(outlineThickness: 0.5),
        );

        final masked = tester.widget<Text>(
          find.descendant(
            of: find.byType(ShaderMask),
            matching: find.byType(Text),
          ),
        );
        expect(masked.style?.foreground, isNull);
        expect(find.byType(Text), findsNWidgets(2));
      });
    });
    group('look', () {
      testWidgets('casts the halo of a neon look around the glyphs', (
        tester,
      ) async {
        final neon = TextEffects.none.withLookType(TextLookType.neon);
        await pump(tester, effects: neon);

        final shadows = tester.widget<Text>(find.byType(Text)).style?.shadows;
        expect(shadows, neon.look!.shadowsAt(style.fontSize!));
      });

      testWidgets('lays the band of a shine over the fill', (tester) async {
        await pump(
          tester,
          effects: TextEffects.none.withLookType(TextLookType.shine),
        );

        expect(find.byType(ShaderMask), findsOneWidget);
      });

      testWidgets('draws a hollow look as its outline alone', (tester) async {
        final hollow = TextEffects.none.withLookType(TextLookType.hollow);
        await pump(tester, effects: hollow);

        final outline = tester
            .widgetList<Text>(find.byType(Text))
            .map((text) => text.style?.foreground)
            .whereType<Paint>()
            .single;
        expect(outline.style, PaintingStyle.stroke);
        expect(outline.color, hollow.look!.color);
        expect(outline.strokeWidth, greaterThan(0));
      });

      testWidgets('lets a wave look draw the text in strips along its wave', (
        tester,
      ) async {
        await pump(
          tester,
          effects: TextEffects.none.withLookType(TextLookType.wave),
        );
        final box = tester.renderObject<RenderBox>(
          find.byType(TextEffectsPreviewText),
        );
        final context = TestRecordingPaintingContext(TestRecordingCanvas());
        box.paint(context, Offset.zero);
        final calls = (context.canvas as TestRecordingCanvas).invocations;
        final shifts = {
          for (final call in calls)
            if (call.invocation.memberName == #translate)
              call.invocation.positionalArguments[1] as double,
        };

        // Drawn by the look, not as plain text.
        expect(find.byType(Text), findsNothing);
        expect(box.size.width, greaterThan(style.fontSize!));
        expect(
          calls.where((call) => call.invocation.memberName == #drawPicture),
          isNotEmpty,
        );
        expect(shifts.length, greaterThan(3));
      });

      testWidgets('fills a wave look with the gradient', (tester) async {
        const red = Color(0xFFFF0000);
        final boundary = GlobalKey();
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                key: boundary,
                child: TextEffectsPreviewText(
                  'Hello',
                  style: style,
                  effects: TextEffects.none.withLookType(TextLookType.wave),
                  gradient: const TextGradient(colors: [red, red]),
                ),
              ),
            ),
          ),
        );
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final pixels = await tester.runAsync(() async {
          final image = await render.toImage();
          final data = await image.toByteData();
          image.dispose();
          return data!;
        });

        // White letters with the gradient lose their green: count the
        // opaque pixels that are red, not white.
        var redPixels = 0;
        for (var i = 0; i < pixels!.lengthInBytes; i += 4) {
          final (r, g, a) = (
            pixels.getUint8(i),
            pixels.getUint8(i + 1),
            pixels.getUint8(i + 3),
          );
          if (a > 200 && r > 200 && g < 60) redPixels++;
        }
        expect(redPixels, greaterThan(50));
      });

      testWidgets('lays a wave look out again once its font loads', (
        tester,
      ) async {
        // Editor fonts are downloaded at runtime, so a preview can first lay
        // out in a fallback font. The family is unique to this test, so it
        // is not loaded yet.
        const family = 'WavePreviewLateFont';
        Future<Size> pumpIn(TextLookType type) async {
          await tester.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: Center(
                child: TextEffectsPreviewText(
                  'Hello',
                  style: const TextStyle(fontFamily: family, fontSize: 30),
                  effects: TextEffects.none.withLookType(type),
                ),
              ),
            ),
          );
          return tester.getSize(find.byType(TextEffectsPreviewText));
        }

        final before = await pumpIn(TextLookType.wave);
        await tester.runAsync(() async {
          final bytes = File(
            'assets/fonts/Pacifico-Regular.ttf',
          ).readAsBytesSync();
          await (FontLoader(
            family,
          )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
        });
        await tester.pump();
        final after = tester.getSize(find.byType(TextEffectsPreviewText));
        // The same text without the wave, laid out in the loaded font.
        final loaded = await pumpIn(TextLookType.neon);

        expect(loaded, isNot(before));
        expect(after, loaded);
      });
    });
  });
}
