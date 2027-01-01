// ABOUTME: The Divine watermark as a layer the creator can move, scale or
// ABOUTME: delete, kept in the meta of its layer.

import 'package:equatable/equatable.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

/// The watermark an editor layer shows: the Divine wordmark over [text].
class WatermarkLayerData extends Equatable {
  /// Creates a [WatermarkLayerData].
  const WatermarkLayerData({required this.text});

  /// The [infoStickerLayerKindKey] value of a watermark layer.
  static const layerKind = 'divine.watermark';

  static const _textKey = 'text';

  /// The text under the wordmark, naming the creator.
  final String text;

  /// This watermark as its layer's meta stores it.
  Map<String, dynamic> toMeta() => {
    infoStickerLayerKindKey: layerKind,
    _textKey: text,
  };

  /// The watermark [meta] describes, or `null` when it describes none.
  static WatermarkLayerData? fromMeta(Map<String, dynamic>? meta) =>
      switch (meta) {
        {infoStickerLayerKindKey: layerKind, _textKey: final String text} =>
          WatermarkLayerData(text: text),
        _ => null,
      };

  /// The watermark [layer] shows, or `null` for any other layer.
  static WatermarkLayerData? of(Layer layer) => layer is WidgetLayer
      ? fromMeta(layer.exportConfigs.meta) ?? fromMeta(layer.meta)
      : null;

  @override
  List<Object?> get props => [text];
}
