import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight.dart';

/// A flight that follows [route] and takes off from [canvasFrame], for an
/// editor without a video or post details without an editor. Whoever gets it
/// disposes it.
EditorMetadataFlight testEditorMetadataFlight({
  required Animation<double> route,
  required Rect canvasFrame,
}) {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawPaint(ui.Paint());
  final recording = recorder.endRecording();
  final flight = EditorMetadataFlight(
    picture: EditorCanvasPicture(
      image: recording.toImageSync(9, 16),
      source: const Rect.fromLTWH(0, 0, 9, 16),
    ),
    canvasFrame: () => RRect.fromRectAndRadius(canvasFrame, Radius.zero),
  )..follow(route);
  recording.dispose();
  return flight;
}
