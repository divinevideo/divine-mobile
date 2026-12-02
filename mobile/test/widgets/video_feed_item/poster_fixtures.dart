// ABOUTME: Poster fixtures shared by the baked-poster and backdrop tests.
// ABOUTME: Real PNG bytes and a first-frame reader for ImageStreams.

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// A 96 × 96 PNG: green caps above and below a red|blue band, so a wide crop
/// keeps the red/blue boundary and a tall crop reaches the green.
Future<Uint8List> stripedPosterPng() async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
    ..drawColor(const Color(0xff00ff00), BlendMode.src)
    ..drawRect(
      const Rect.fromLTWH(0, 32, 48, 32),
      Paint()..color = const Color(0xffff0000),
    )
    ..drawRect(
      const Rect.fromLTWH(48, 32, 48, 32),
      Paint()..color = const Color(0xff0000ff),
    );
  final picture = recorder.endRecording();
  final image = picture.toImageSync(96, 96);
  picture.dispose();
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return bytes!.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

/// The first frame [stream] delivers, or the error it reports.
Future<ImageInfo> readFirstFrame(ImageStream stream) async {
  final ready = Completer<ImageInfo>();
  final listener = ImageStreamListener(
    (image, _) => ready.complete(image),
    onError: ready.completeError,
  );
  stream.addListener(listener);
  try {
    return await ready.future;
  } finally {
    stream.removeListener(listener);
  }
}
