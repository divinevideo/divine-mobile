// ABOUTME: Measures the widest word of a text, so callers can stop the text
// ABOUTME: from growing before that word would be split across two lines.

import 'package:flutter/widgets.dart';

/// The width of the widest word of [text] in [style], before text scaling.
///
/// A word is a run the line breaker will not split, by its own rules: Chinese
/// and Japanese break between characters, for example. The weight is the one a
/// [Text] draws when the platform asks for bold text.
double widestWordWidth(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: MediaQuery.boldTextOf(context)
          ? style.copyWith(fontWeight: FontWeight.bold)
          : style,
    ),
    textDirection: Directionality.of(context),
    locale: Localizations.maybeLocaleOf(context),
  )..layout();
  final width = painter.minIntrinsicWidth;
  painter.dispose();
  return width;
}
