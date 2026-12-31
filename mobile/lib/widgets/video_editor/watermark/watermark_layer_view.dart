// ABOUTME: Draws the Divine watermark as an editor layer, and builds that
// ABOUTME: layer at the size and place a saved video's watermark has.

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/constants/watermark_constants.dart';
import 'package:openvine/models/video_editor/watermark_layer.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

/// The wordmark over the creator's name, laid out like the watermark drawn
/// onto a saved video.
///
/// Lays out at [designSizeOf]; its layer scales it to the canvas.
class WatermarkLayerView extends StatelessWidget {
  /// Creates a [WatermarkLayerView].
  const WatermarkLayerView({required this.data, super.key});

  /// What the watermark says.
  final WatermarkLayerData data;

  /// How wide the video is that the watermark is laid out for.
  static const _frameWidth = 1080.0;

  static const double _wordmarkWidth =
      _frameWidth * WatermarkConstants.wordmarkWidthFraction;
  static const double _wordmarkHeight =
      _wordmarkWidth / WatermarkConstants.wordmarkAspectRatio;
  static const double _fontSize =
      _wordmarkWidth * WatermarkConstants.fontSizeFraction;
  static const double _gap = _fontSize * WatermarkConstants.gapFraction;
  static const double _maxTextWidth =
      _frameWidth - 2 * WatermarkConstants.margin;

  static TextStyle get _textStyle => VineTheme.labelLargeFont(
    color: VineTheme.whiteText.withValues(
      alpha: WatermarkConstants.opacity,
    ),
  ).copyWith(fontSize: _fontSize);

  /// The size of [data]'s watermark on a video [_frameWidth] wide.
  static Size designSizeOf(WatermarkLayerData data) {
    final painter = TextPainter(
      text: TextSpan(text: data.text, style: _textStyle),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: _maxTextWidth);
    final size = Size(
      math.max(_wordmarkWidth, painter.width),
      _wordmarkHeight + _gap + painter.height,
    );
    painter.dispose();
    return size;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: _gap,
      children: [
        Image.asset(
          WatermarkConstants.wordmarkAssetPath,
          width: _wordmarkWidth,
          height: _wordmarkHeight,
          opacity: const AlwaysStoppedAnimation(
            WatermarkConstants.opacity,
          ),
          excludeFromSemantics: true,
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxTextWidth),
          child: Text(
            data.text,
            style: _textStyle,
            // Part of the picture, so it does not follow the system's text
            // size, and a name reads the same in every language.
            textScaler: TextScaler.noScaling,
            textDirection: TextDirection.ltr,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// The layer of [data]'s watermark in the bottom right corner, where a video
/// saved with the watermark has it.
///
/// [frameSize] is the part of the editor's canvas the video keeps.
WidgetLayer watermarkWidgetLayer(
  WatermarkLayerData data, {
  required Size frameSize,
}) {
  final scale = frameSize.width / WatermarkLayerView._frameWidth;
  final size = WatermarkLayerView.designSizeOf(data) * scale;
  const margin = WatermarkConstants.margin;
  final meta = data.toMeta();
  return WidgetLayer(
    width: size.width,
    // Measured from the middle of the canvas, which is also the middle of
    // the part the video keeps.
    offset: Offset(
      (frameSize.width - size.width) / 2 - margin * scale,
      (frameSize.height - size.height) / 2 - margin * scale,
    ),
    widget: WatermarkLayerView(data: data),
    meta: meta,
    exportConfigs: WidgetLayerExportConfigs(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      meta: meta,
    ),
  );
}
