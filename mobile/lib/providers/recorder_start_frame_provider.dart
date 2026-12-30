// ABOUTME: Keeps the frame the recorder's video starts on ready, so the editor
// ABOUTME: can open out of the recorder with it.

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/blocs/video_recorder/loop_start_frame/loop_start_frame_cubit.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/providers/clip_manager_provider.dart';

/// Extracts the frame of the first clip as soon as there is one, for as long
/// as the recorder watches it.
final Provider<RecorderStartFrame> recorderStartFrameProvider =
    Provider.autoDispose<RecorderStartFrame>((
      ref,
    ) {
      final startFrame = RecorderStartFrame();
      ref.listen(
        clipManagerProvider.select((state) => state.firstClipOrNull),
        (_, clip) => startFrame.prepare(clip),
        fireImmediately: true,
      );
      return startFrame;
    });

/// The frame the video of the recorder's clips starts on.
class RecorderStartFrame {
  RecorderStartFrame({
    LoopStartFrameExtractor extract = LoopStartFrameCubit.extractStartFrame,
  }) : _extract = extract;

  final LoopStartFrameExtractor _extract;

  DivineVideoClip? _clip;
  Future<Uint8List?>? _pending;
  Uint8List? _bytes;

  /// Starts extracting the frame [clip] starts on, unless it already has. A
  /// stop motion has no video to extract it from.
  void prepare(DivineVideoClip? clip) {
    if (clip?.video != null) of(clip!).ignore();
  }

  /// The frame [clip] starts on if it is there already.
  Uint8List? readyFor(DivineVideoClip clip) => _isFor(clip) ? _bytes : null;

  /// The frame [clip] starts on, or `null` if it has none to show. One that
  /// failed is extracted again.
  Future<Uint8List?> of(DivineVideoClip clip) {
    final pending = _pending;
    if (pending != null && _isFor(clip)) return pending;
    _clip = clip;
    _bytes = null;
    return _pending = _load(clip);
  }

  bool _isFor(DivineVideoClip clip) {
    final current = _clip;
    return current != null && LoopStartFrameCubit.startAlike(current, clip);
  }

  Future<Uint8List?> _load(DivineVideoClip clip) async {
    Uint8List? frame;
    try {
      frame = await _extract(clip);
      if (frame?.isEmpty ?? false) frame = null;
      return frame;
    } finally {
      if (identical(_clip, clip)) {
        _bytes = frame;
        if (frame == null) _clip = null;
      }
    }
  }
}
