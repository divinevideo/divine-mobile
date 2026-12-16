import 'package:divine_text_looks/src/breathe_text_look.dart';
import 'package:divine_text_looks/src/chrome_text_look.dart';
import 'package:divine_text_looks/src/echo_text_look.dart';
import 'package:divine_text_looks/src/hollow_text_look.dart';
import 'package:divine_text_looks/src/rainbow_text_look.dart';
import 'package:divine_text_looks/src/wave_text_look.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect;

/// The looks Divine draws itself, each registered with
/// `TextLayerEffect.registerCustom` under its id.
///
/// A layer stores only the id, so an id must never change once a look has
/// shipped: drafts saved with it would load without the look.
abstract final class DivineTextLooks {
  /// Letters drawn as their outline alone, in the look's color.
  static const hollow = HollowTextLook();

  /// Fading copies of the letters trailing down and to the right.
  static const echo = EchoTextLook();

  /// A polished metal fill: sky above a horizon, ground below it.
  static const chrome = ChromeTextLook();

  /// The letters ripple up and down in a wave running to the right.
  static const wave = WaveTextLook();

  /// A rainbow running across the letters.
  static const rainbow = RainbowTextLook();

  /// A glow that slowly swells and fades.
  static const breathe = BreatheTextLook();

  /// Every look Divine draws itself.
  static const List<CustomTextLayerEffect> all = [
    hollow,
    echo,
    chrome,
    wave,
    rainbow,
    breathe,
  ];

  /// Registers [all], so the editor, its previews and exports draw them.
  ///
  /// Idempotent. Must run before a saved layer that uses one is drawn,
  /// which is why app startup calls it.
  static void register() {
    all.forEach(TextLayerEffect.registerCustom);
  }
}
