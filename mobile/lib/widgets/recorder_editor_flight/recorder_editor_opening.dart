// ABOUTME: What the recorder hands the editor it opens: the clip button to
// ABOUTME: grow out of, and the picture of the clip the video starts with.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/observability/editor_ready_trace.dart';
import 'package:openvine/providers/recorder_start_frame_provider.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_clip_origin.dart';

/// The recorder's request for the editor.
class RecorderEditorOpening extends EditorOpenRequest {
  /// [firstClip] is the clip the video starts with, and [startFrame] holds the
  /// frame it starts on.
  RecorderEditorOpening({
    required this.firstClip,
    required RecorderStartFrame startFrame,
  }) : _startFrame = startFrame {
    startFrame.prepare(firstClip);
  }

  final DivineVideoClip? firstClip;
  final RecorderStartFrame _startFrame;

  /// The button the editor opens out of, or `null` to only fade in. Set right
  /// before the editor's route is pushed.
  RecorderClipOrigin? origin;

  /// The frame [clip] starts on, for the editor's own loading picture.
  Future<Uint8List?> startFrameOf(DivineVideoClip clip) => _startFrame.of(clip);

  /// The frame the video starts on once it is known, or `null` if there is
  /// none to wait for.
  Future<Uint8List?> loadStartFrame() async {
    final clip = firstClip;
    if (clip?.video == null) return null;
    try {
      return await _startFrame.of(clip!);
    } catch (_) {
      // The editor extracts it again for its loading picture and reports it.
      return null;
    }
  }

  /// The picture that flies, see [pictureOf].
  ImageProvider? get picture => switch (firstClip) {
    final clip? => pictureOf(clip, _startFrame),
    null => null,
  };

  /// The picture of [clip] to open the editor with: the frame the video starts
  /// on, which the editor shows in its place. The clip's thumbnail, taken a
  /// moment later, only stands in for a frame that is not there yet, or for a
  /// stop motion, whose thumbnail is its first still.
  static ImageProvider? pictureOf(
    DivineVideoClip clip,
    RecorderStartFrame startFrame,
  ) {
    final frame = startFrame.readyFor(clip);
    if (frame != null) return MemoryImage(frame);
    return switch (clip.thumbnailPath) {
      final path? => FileImage(File(path)),
      null => null,
    };
  }

  /// [picture] at the size it flies in: at most as tall as the screen, as a
  /// stop motion's is a full camera photo.
  static ImageProvider sized(ImageProvider picture, BuildContext context) =>
      ResizeImage(
        picture,
        height:
            (MediaQuery.sizeOf(context).height *
                    MediaQuery.devicePixelRatioOf(context))
                .round(),
      );
}
