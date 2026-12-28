// ABOUTME: Draws an emoji once into the square picture the emoji rain stores,
// ABOUTME: in this phone's emoji font, as a base64-encoded PNG.

import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// The side of the square picture [emojiPictureOf] draws, in pixels.
const emojiPictureSize = 128;

/// The empty edge the picture keeps around the emoji, in pixels, so the
/// renderers' filtering never reaches past it.
const _margin = 4;

/// The size the emoji is drawn at before it is cut out and scaled into the
/// picture: large enough that scaling down keeps it sharp.
const _fontSize = 160.0;

/// The room the emoji is first drawn with around it, for glyphs that reach
/// past their line.
const _padding = 32;

/// The lowest alpha, out of 255, that counts as part of the emoji when it is
/// cut out of the canvas.
const _alphaFloor = 8;

/// Draws [emoji] in this phone's emoji font into an [emojiPictureSize]
/// square PNG, base64-encoded: the emoji cut out of what it draws, centred
/// and scaled to fill the square. `null` when [emoji] draws nothing.
///
/// The same emoji draws differently on an iPhone and an Android phone, so
/// the emoji rain stores this picture and the renderers draw it rather than
/// the text: a draft then shows the emoji it was made with on any phone.
Future<String?> emojiPictureOf(String emoji) async {
  if (emoji.isEmpty) return null;
  final drawn = await _draw(emoji);
  try {
    final pixels = await drawn.toByteData();
    if (pixels == null) return null;
    final bounds = _opaqueBounds(pixels, drawn.width, drawn.height);
    if (bounds == null) return null;
    final picture = await _fit(drawn, bounds);
    try {
      final png = await picture.toByteData(format: ui.ImageByteFormat.png);
      return png == null ? null : base64Encode(png.buffer.asUint8List());
    } finally {
      picture.dispose();
    }
  } finally {
    drawn.dispose();
  }
}

/// [emoji] drawn at [_fontSize] on one line, with [_padding] around it.
Future<ui.Image> _draw(String emoji) {
  final builder = ui.ParagraphBuilder(
    ui.ParagraphStyle(
      fontFamily: emojiFontFamily,
      fontSize: _fontSize,
      height: 1,
    ),
  )..addText(emoji);
  final paragraph = builder.build()
    ..layout(const ui.ParagraphConstraints(width: double.infinity));
  final width = paragraph.longestLine.ceil() + 2 * _padding;
  final height = paragraph.height.ceil() + 2 * _padding;
  final recorder = ui.PictureRecorder();
  ui.Canvas(
    recorder,
  ).drawParagraph(paragraph, const ui.Offset(_padding * 1.0, _padding * 1.0));
  paragraph.dispose();
  final picture = recorder.endRecording();
  return picture.toImage(width, height).whenComplete(picture.dispose);
}

/// The emoji font the phone draws emoji in; the engine falls back to the
/// system's own emoji font where this one is missing.
String get emojiFontFamily => switch (defaultTargetPlatform) {
  TargetPlatform.iOS || TargetPlatform.macOS => 'Apple Color Emoji',
  TargetPlatform.windows => 'Segoe UI Emoji',
  _ => 'Noto Color Emoji',
};

/// The smallest rectangle of [pixels], RGBA rows of [width] by [height],
/// that holds every pixel at least [_alphaFloor] opaque; `null` when none is.
ui.Rect? _opaqueBounds(ByteData pixels, int width, int height) {
  var left = width;
  var top = height;
  var right = -1;
  var bottom = -1;
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      if (pixels.getUint8((y * width + x) * 4 + 3) < _alphaFloor) continue;
      left = min(left, x);
      right = max(right, x);
      top = min(top, y);
      bottom = max(bottom, y);
    }
  }
  if (right < 0) return null;
  return ui.Rect.fromLTRB(
    left.toDouble(),
    top.toDouble(),
    right + 1.0,
    bottom + 1.0,
  );
}

/// [bounds] of [image] scaled to fill an [emojiPictureSize] square inside
/// its [_margin], keeping its shape, and centred in it.
Future<ui.Image> _fit(ui.Image image, ui.Rect bounds) {
  const inner = emojiPictureSize - 2 * _margin;
  final scale = inner / max(bounds.width, bounds.height);
  final size = ui.Size(bounds.width * scale, bounds.height * scale);
  final target = ui.Rect.fromCenter(
    center: const ui.Offset(emojiPictureSize / 2, emojiPictureSize / 2),
    width: size.width,
    height: size.height,
  );
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImageRect(
    image,
    bounds,
    target,
    ui.Paint()..filterQuality = ui.FilterQuality.high,
  );
  final picture = recorder.endRecording();
  return picture
      .toImage(emojiPictureSize, emojiPictureSize)
      .whenComplete(picture.dispose);
}
