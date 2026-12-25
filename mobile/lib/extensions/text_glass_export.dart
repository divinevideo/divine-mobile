// ABOUTME: Turns the glass a text's letters are cut from (the Glass text
// ABOUTME: effect) into the layer glass the video renderer bends with.

import 'package:openvine/extensions/layer_animation_storage.dart'
    show ExportLayerMapping;
import 'package:pro_image_editor/pro_image_editor.dart' show ExportedLayerGlass;
import 'package:pro_video_editor/pro_video_editor.dart' show LayerGlass;

/// Reads the glass of a text for the export.
extension TextGlassExport on ExportedLayerGlass {
  /// This glass in the pixels of the rendered video, where [mapping] places
  /// the text.
  LayerGlass divineGlassForExport({required ExportLayerMapping mapping}) =>
      LayerGlass(
        refraction: glass.refraction * mapping.scale,
        bevel: glass.bevel * mapping.scale,
        blur: glass.blur * mapping.scale,
        dispersion: glass.dispersion,
      );
}
