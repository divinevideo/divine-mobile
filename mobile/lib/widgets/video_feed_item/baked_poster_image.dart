// ABOUTME: Bakes a cropped, blurred, dimmed poster bitmap for a letterbox band.
// ABOUTME: The ordinary Flutter image cache shares equal bands and owns disposal.

import 'dart:async';
import 'dart:ui' as ui;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/painting.dart';
import 'package:unified_logger/unified_logger.dart';

/// Cache key for [BakedPosterImage]: a different crop or blur radius in
/// bitmap pixels needs a different image.
typedef BakedPosterKey = ({Object source, Size layout, int width, int height});

/// Transforms the source's first decoded frame into the finished band. Keeping
/// the original provider's completer preserves its loading and cancellation.
@immutable
class BakedPosterImage extends ImageProvider<BakedPosterKey> {
  const BakedPosterImage(this.source, this.layout, this.width, this.height);

  /// Blur sigma in logical pixels, the radius of the live blur it replaced.
  static const double blurSigma = 30;

  /// Opacity baked into the band: the 50% the old `Opacity` layer drew.
  static const double opacity = 128 / 255;

  /// The provider whose first decoded frame is baked.
  final ImageProvider<Object> source;

  /// Logical band size: sets the crop's shape and the blur's scale.
  final Size layout;

  /// Baked bitmap width in pixels.
  final int width;

  /// Baked bitmap height in pixels.
  final int height;

  @override
  Future<BakedPosterKey> obtainKey(ImageConfiguration configuration) => source
      .obtainKey(configuration)
      .then(
        (key) => (source: key, layout: layout, width: width, height: height),
      );

  @override
  ImageStreamCompleter loadImage(
    BakedPosterKey key,
    ImageDecoderCallback decode,
  ) {
    final stream = source.loadImage(
      key.source,
      (buffer, {getTargetSize}) async =>
          _PosterCodec(await decode(buffer, getTargetSize: getTargetSize), key),
    );
    // Like ResizeImage, evict the derived key as well if a load fails so that
    // a subsequent mount can retry.
    stream.addEphemeralErrorListener((_, _) {
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(key));
    });
    return stream;
  }

  // Value equality keeps a rebuilt Image from resolving the band again.
  @override
  bool operator ==(Object other) =>
      other is BakedPosterImage &&
      other.source == source &&
      other.layout == layout &&
      other.width == width &&
      other.height == height;

  @override
  int get hashCode => Object.hash(source, layout, width, height);
}

class _PosterCodec implements ui.Codec {
  _PosterCodec(this.source, this.key);

  final ui.Codec source;
  final BakedPosterKey key;

  @override
  int get frameCount => 1;

  @override
  int get repetitionCount => 0;

  @override
  Future<ui.FrameInfo> getNextFrame() async {
    final frame = await source.getNextFrame();
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final bounds = Rect.fromLTWH(
        0,
        0,
        key.width.toDouble(),
        key.height.toDouble(),
      );
      final sourceSize = Size(
        frame.image.width.toDouble(),
        frame.image.height.toDouble(),
      );
      final crop = applyBoxFit(BoxFit.cover, sourceSize, key.layout).source;
      // The crop keeps the logical band's shape, but each bitmap axis is
      // capped on its own, so the bitmap can be squashed: each axis needs its
      // own sigma.
      canvas
        ..saveLayer(
          bounds,
          Paint()
            ..imageFilter = ui.ImageFilter.blur(
              sigmaX: BakedPosterImage.blurSigma * key.width / key.layout.width,
              sigmaY:
                  BakedPosterImage.blurSigma * key.height / key.layout.height,
            ),
        )
        ..drawImageRect(
          frame.image,
          Alignment.center.inscribe(crop, Offset.zero & sourceSize),
          bounds,
          Paint()
            ..color = VineTheme.whiteText.withValues(
              alpha: BakedPosterImage.opacity,
            )
            ..filterQuality = FilterQuality.medium,
        )
        ..restore();
      final picture = recorder.endRecording();
      try {
        return _PosterFrame(await picture.toImage(key.width, key.height));
      } finally {
        picture.dispose();
      }
    } on Object catch (error, stackTrace) {
      // The image stream reports this silently, so a failed bake would
      // otherwise look exactly like a video without a poster.
      Log.warning(
        'Baking a ${key.width}x${key.height} poster for a '
        '${key.layout.width}x${key.layout.height} band failed',
        name: 'BakedPosterImage',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    } finally {
      frame.image.dispose();
    }
  }

  @override
  void dispose() => source.dispose();
}

class _PosterFrame implements ui.FrameInfo {
  _PosterFrame(this.image);

  @override
  final ui.Image image;

  @override
  Duration get duration => Duration.zero;
}
