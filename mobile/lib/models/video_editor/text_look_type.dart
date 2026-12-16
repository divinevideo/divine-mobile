// ABOUTME: The looks the text style panel offers, in the order it shows
// ABOUTME: them: pro_image_editor's own and the ones Divine draws itself
// ABOUTME: (#11945).

import 'package:divine_text_looks/divine_text_looks.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/painting.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectType;

/// A look the text style panel offers: one pro_image_editor draws
/// ([builtIn]) or one Divine draws itself ([custom]).
///
/// To add a look, add a [CustomTextLayerEffect] to [DivineTextLooks], a value
/// here, and its name in the style panel.
enum TextLookType {
  /// A neon tube.
  neon(builtIn: TextLayerEffectType.neon, defaultColor: VineTheme.accentPink),

  /// A soft glow.
  glow(builtIn: TextLayerEffectType.glow),

  /// A 3D block under the letters.
  block(builtIn: TextLayerEffectType.block, defaultColor: VineTheme.vineGreen),

  /// A red and a cyan copy pulled apart.
  rgbSplit(builtIn: TextLayerEffectType.rgbSplit, takesColor: false),

  /// The color split, jumping now and then with torn bands.
  glitch(builtIn: TextLayerEffectType.glitch, takesColor: false),

  /// A band of light sweeping across the letters. A white band would not
  /// show on white letters, so it starts yellow.
  shine(
    builtIn: TextLayerEffectType.shine,
    defaultColor: VineTheme.accentYellow,
  ),

  /// The outline of the letters alone.
  hollow(custom: DivineTextLooks.hollow),

  /// Fading copies trailing the letters.
  echo(custom: DivineTextLooks.echo, defaultColor: VineTheme.accentBlue),

  /// A polished metal fill.
  chrome(custom: DivineTextLooks.chrome, takesColor: false),

  /// The letters ripple in a wave, in their own color.
  wave(custom: DivineTextLooks.wave, takesColor: false),

  /// A rainbow running across the letters.
  rainbow(custom: DivineTextLooks.rainbow, takesColor: false),

  /// A glow that swells and fades.
  breathe(
    custom: DivineTextLooks.breathe,
    defaultColor: VineTheme.accentViolet,
  );

  const TextLookType({
    this.builtIn,
    this.custom,
    this.defaultColor = VineTheme.whiteText,
    this.takesColor = true,
  }) : assert(
         (builtIn == null) != (custom == null),
         'A look is either built in or drawn by Divine',
       );

  /// The pro_image_editor effect this look is, or `null` for one Divine
  /// draws.
  final TextLayerEffectType? builtIn;

  /// The look Divine draws, or `null` for one built into pro_image_editor.
  final CustomTextLayerEffect? custom;

  /// The color the look starts in: one that suits it on the white text most
  /// titles use. Fixed rather than adaptive, since the look is drawn over
  /// the video, not an app surface.
  final Color defaultColor;

  /// Whether the user can pick the look's color; looks drawn in fixed
  /// colors, or in the text's own, cannot.
  final bool takesColor;

  /// This look in [color] at [intensity].
  ///
  /// Registers Divine's looks first, so the effect always draws, even
  /// before app startup has done so, as in tests.
  TextLayerEffect effect({required Color color, required double intensity}) {
    final custom = this.custom;
    if (custom == null) {
      return TextLayerEffect(
        type: builtIn!,
        color: color,
        intensity: intensity,
      );
    }
    DivineTextLooks.register();
    return TextLayerEffect.custom(
      custom.id,
      color: color,
      intensity: intensity,
    );
  }

  /// The look [effect] is, or `null` for no effect or one this app does not
  /// offer, such as a look of a newer version.
  static TextLookType? of(TextLayerEffect? effect) {
    if (effect == null) return null;
    final id = effect.customId;
    for (final look in values) {
      final matches = id == null
          ? look.builtIn == effect.type
          : look.custom?.id == id;
      if (matches) return look;
    }
    return null;
  }
}
