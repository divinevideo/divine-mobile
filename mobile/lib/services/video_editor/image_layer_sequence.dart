// ABOUTME: Folds the image layers one editor layer exports as, one per image
// ABOUTME: shown after the other, into one layer that plays them in sequence,
// ABOUTME: and loops the frames of a text effect that plays (#11945) or of an
// ABOUTME: animated sticker.

import 'dart:typed_data';

import 'package:openvine/services/video_editor/sticker_frames.dart'
    show StickerLoopExportedLayer;
import 'package:pro_image_editor/pro_image_editor.dart' show ExportedLayer;
import 'package:pro_video_editor/pro_video_editor.dart'
    show EditorLayerImage, ImageLayer, ImageLayerFrame;

/// The image layers [item] exports as, from [parts], one for each of its
/// `ExportedLayer.frames`: one looping sequence of its
/// [ExportedLayer.effectFrames] when its text effect plays (an animated
/// look such as the glitch or the wave, see `TextLayer.playsEffect`), the
/// loop of an animated sticker, one sequence of [parts] when it shows several
/// images one after the other, see [imageLayerSequence], or [parts] as they
/// are.
List<ImageLayer> foldImageLayers(ExportedLayer item, List<ImageLayer> parts) {
  if (item is StickerLoopExportedLayer) {
    return [_loopImageLayer(item.loop, parts.first)];
  }
  if (item.effectFrames.isNotEmpty) {
    return [effectLoopImageLayer(item, parts.first)];
  }
  return parts.length > 1 ? [imageLayerSequence(parts)] : parts;
}

/// The frames of [item]'s text effect as one layer that loops them from its
/// start, as the editor plays them, for as long as it shows. Where and how
/// they are drawn comes from [still], the layer its still image exports as.
ImageLayer effectLoopImageLayer(ExportedLayer item, ImageLayer still) =>
    _loopImageLayer([
      for (final bytes in item.effectFrames)
        (bytes: bytes, duration: item.effectFrameDuration),
    ], still);

ImageLayer _loopImageLayer(
  List<({Uint8List bytes, Duration duration})> loop,
  ImageLayer still,
) {
  return ImageLayer.sequence(
    frames: [
      for (final (:bytes, :duration) in loop)
        ImageLayerFrame(
          image: EditorLayerImage.memory(bytes),
          duration: duration,
        ),
    ],
    startTime: still.startTime,
    endTime: still.endTime,
    offset: still.offset,
    size: still.size,
    rotation: still.rotation,
    animations: still.animations,
    animationStartTime: still.animationStartTime,
    animationEndTime: still.animationEndTime,
    keyframes: still.keyframes,
    keyframeClock: still.keyframeClock,
    blendMode: still.blendMode,
    shapeMask: still.shapeMask,
  );
}

/// The image layers [parts] of one editor layer — one for each image it
/// shows, each starting where the one before ends — as one layer that plays
/// them as a frame sequence.
///
/// A text that types itself out, reveals word by word or lights its words up
/// one at a time exports an image for every step. Android draws every layer
/// with its own time range as a pass over the whole picture, so a long
/// typewriter text made the export crawl; a sequence is one overlay that
/// swaps its image.
///
/// Every frame lasts from its part's start until the next part starts, and
/// the last one holds until the last part ends. Where and how the frames are
/// drawn comes from the first part, which all parts share.
ImageLayer imageLayerSequence(List<ImageLayer> parts) {
  final first = parts.first;
  final frames = <ImageLayerFrame>[];
  for (final (index, part) in parts.indexed) {
    final duration = index < parts.length - 1
        ? (parts[index + 1].startTime ?? Duration.zero) -
              (part.startTime ?? Duration.zero)
        : _lastFrameDuration;
    // A step squeezed to nothing by the output timeline never shows.
    if (duration <= Duration.zero) continue;
    frames.add(ImageLayerFrame(image: part.image, duration: duration));
  }
  return ImageLayer.sequence(
    frames: frames,
    startTime: first.startTime,
    endTime: parts.last.endTime,
    offset: first.offset,
    size: first.size,
    rotation: first.rotation,
    // The last frame holds until the layer ends.
    loop: false,
    animations: first.animations,
    animationStartTime: first.animationStartTime,
    animationEndTime: first.animationEndTime,
    keyframes: first.keyframes,
    keyframeClock: first.keyframeClock,
    blendMode: first.blendMode,
    shapeMask: first.shapeMask,
    glass: first.glass,
  );
}

/// How long the last frame of a sequence lasts; it holds until the layer
/// ends anyway, as the sequence does not loop.
const _lastFrameDuration = Duration(seconds: 1);
