// ABOUTME: Tests for CaptionStylePreview: it loops the given cues, wraps them
// ABOUTME: only between words, and a word-highlighting style lights up their
// ABOUTME: words one after another.

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/caption_preview_cues.dart';
import 'package:openvine/models/video_editor/caption_style.dart';
import 'package:openvine/models/video_editor/caption_style_preset.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/caption_style_preview.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show RoundedBackgroundText, TextHighlightStyle;

extension on CaptionStyle {
  /// This style with the way its lit words stand out replaced.
  CaptionStyle withWords({
    TextHighlightStyle highlightStyle = const TextHighlightStyle(),
    bool keepsSpokenWordsLit = false,
  }) => CaptionStyle(
    font: font,
    color: color,
    background: background,
    colorMode: colorMode,
    enter: enter,
    leave: leave,
    highlightColor: highlightColor,
    highlightStyle: highlightStyle,
    keepsSpokenWordsLit: keepsSpokenWordsLit,
  );
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  const highlightColor = Color(0xFF27C58B);

  Future<void> pump(
    WidgetTester tester, {
    required CaptionStyle style,
    required double loopValue,
    CaptionPreviewCues cues = CaptionPreviewCues.fallback,
    double width = 200,
    double height = 80,
    double fontSizeFactor = 0.62,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Center(
          child: CaptionStylePreview(
            style: style,
            cues: cues,
            loopValue: loopValue,
            loopMs: 2400,
            width: width,
            height: height,
            fontSizeFactor: fontSizeFactor,
          ),
        ),
      ),
    );
  }

  /// The words of the preview caption drawn in [highlightColor]. A caption
  /// without highlights renders plain text, which has no spans at all.
  List<String> litWords(WidgetTester tester) {
    final text = tester.widget<Text>(find.byType(Text));
    final lit = <String>[];
    text.textSpan?.visitChildren((span) {
      if (span is TextSpan && span.style?.color == highlightColor) {
        lit.add(span.text!);
      }
      return true;
    });
    return lit;
  }

  /// The lines the preview caption [text] is wrapped into, grouping its
  /// characters by the line their caret sits on.
  List<String> lines(WidgetTester tester, String text) {
    final paragraph = tester.renderObject<RenderParagraph>(
      find.byType(RichText).last,
    );
    final lines = <double, StringBuffer>{};
    for (var offset = 0; offset < text.length; offset++) {
      final top = paragraph
          .getOffsetForCaret(TextPosition(offset: offset), Rect.zero)
          .dy;
      (lines[top] ??= StringBuffer()).write(text[offset]);
    }
    return [for (final line in lines.values) line.toString().trim()];
  }

  group(CaptionStylePreview, () {
    final karaoke = CaptionCustomStyle.initial()
        .copyWith(
          animation: CaptionAnimationStyle.highlight,
          highlightColor: highlightColor,
        )
        .resolve();

    testWidgets('lights up the sample words one after another', (
      tester,
    ) async {
      await pump(tester, style: karaoke, loopValue: 0);
      expect(litWords(tester), ['Do']);

      await pump(tester, style: karaoke, loopValue: 0.2);
      expect(litWords(tester), ['It']);

      await pump(tester, style: karaoke, loopValue: 0.45);
      expect(litWords(tester), ['For']);
    });

    testWidgets('shows the given cues one after the other', (tester) async {
      const cues = CaptionPreviewCues('Welcome back to', 'my kitchen');
      final style = CaptionCustomStyle.initial().resolve();

      await pump(tester, style: style, cues: cues, loopValue: 0.25);
      expect(find.text('Welcome back to'), findsOneWidget);
      expect(find.text('my kitchen'), findsNothing);

      await pump(tester, style: style, cues: cues, loopValue: 0.75);
      expect(find.text('my kitchen'), findsOneWidget);
      expect(find.text('Welcome back to'), findsNothing);
    });

    testWidgets('wraps a cue only between words', (tester) async {
      const cue = 'Unfortunately we need to talk';

      // The saved styles row: a tile far narrower than the cue's first word.
      await pump(
        tester,
        style: CaptionCustomStyle.initial().resolve(),
        cues: const CaptionPreviewCues(cue, 'Okay'),
        loopValue: 0.25,
        width: 96,
        height: 56,
        fontSizeFactor: 0.5,
      );

      final wrapped = lines(tester, cue);
      expect(wrapped, hasLength(greaterThan(1)));
      expect(wrapped.join(' '), equals(cue));
    });

    testWidgets('keeps the words lit that were already spoken', (tester) async {
      final singAlong = karaoke.withWords(keepsSpokenWordsLit: true);

      await pump(tester, style: singAlong, loopValue: 0);
      expect(litWords(tester), ['Do']);

      await pump(tester, style: singAlong, loopValue: 0.45);
      expect(litWords(tester), ['Do It For']);
    });

    testWidgets('marks the lit word the way the editor layer does', (
      tester,
    ) async {
      const highlightStyle = TextHighlightStyle(boxColor: highlightColor);
      final boxed = karaoke.withWords(highlightStyle: highlightStyle);

      await pump(tester, style: boxed, loopValue: 0.2);

      final text = tester.widget<RoundedBackgroundText>(
        find.byType(RoundedBackgroundText),
      );
      expect(text.text.toPlainText(), 'Do It For');
      expect(text.activeHighlight, const TextRange(start: 3, end: 5));
      expect(text.highlightStyle, highlightStyle);
    });

    testWidgets('keeps its size while an enlarged word moves on', (
      tester,
    ) async {
      final popping = karaoke.withWords(
        highlightStyle: const TextHighlightStyle(scale: 1.5),
      );
      final sizes = <Size>{};
      for (final loopValue in [0.0, 0.2, 0.45]) {
        await pump(tester, style: popping, loopValue: loopValue);
        sizes.add(tester.getSize(find.byType(RoundedBackgroundText)));
      }

      expect(sizes, hasLength(1));
      expect(sizes.single.width, greaterThan(0));
    });

    testWidgets('types the cue out letter by letter', (tester) async {
      final typing = CaptionStylePreset.byId('typing').style;
      final style = CaptionStyle(
        font: karaoke.font,
        color: typing.color,
        background: typing.background,
        colorMode: typing.colorMode,
        enter: typing.enter,
        leave: typing.leave,
      );
      Future<int?> typedAt(double loopValue) async {
        await pump(tester, style: style, loopValue: loopValue);
        return tester
            .widget<RoundedBackgroundText>(find.byType(RoundedBackgroundText))
            .visibleLength;
      }

      expect(await typedAt(0), 0);
      expect(await typedAt(0.05), inInclusiveRange(1, 8));
      // Typed out in full before the cue hands over to the next one.
      expect(await typedAt(0.4), isNull);
    });

    testWidgets('lights up nothing for a style without highlights', (
      tester,
    ) async {
      await pump(
        tester,
        style: CaptionCustomStyle.initial().resolve(),
        loopValue: 0.2,
      );

      // Plain text has no spans at all, so no word is lit in any color.
      expect(tester.widget<Text>(find.byType(Text)).textSpan, isNull);
    });
  });
}
