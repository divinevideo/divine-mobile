import 'package:pro_image_editor/pro_image_editor.dart' show TextLayerEffect;

/// How strong [effect] is, from `0` to `1`.
double lookStrength(TextLayerEffect effect) => effect.intensity.clamp(0.0, 1.0);
