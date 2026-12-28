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
  ),

  /// A neon tube that goes out for a moment now and then.
  flicker(custom: DivineTextLooks.flicker, defaultColor: VineTheme.accentLime),

  /// Dark letters in front of a circling light.
  eclipse(
    custom: DivineTextLooks.eclipse,
    defaultColor: VineTheme.accentOrange,
  ),

  /// A projection with running scanlines.
  hologram(
    custom: DivineTextLooks.hologram,
    defaultColor: VineTheme.accentBlue,
  ),

  /// Flames licking up from the letters.
  fire(custom: DivineTextLooks.fire, takesColor: false),

  /// Polished gold with a wandering glint.
  gold(custom: DivineTextLooks.gold, takesColor: false),

  /// Color rising in the empty letters like water.
  fillUp(custom: DivineTextLooks.fillUp, defaultColor: VineTheme.accentBlue),

  /// Wet paint running down from the letters.
  drip(custom: DivineTextLooks.drip, defaultColor: VineTheme.vineGreen),

  /// The coarse pixels of an old video game, in the text's own color.
  pixel(custom: DivineTextLooks.pixel, takesColor: false),

  /// Halftone dots over the text's own color, in a thick black outline.
  comic(custom: DivineTextLooks.comic, defaultColor: VineTheme.accentPink),

  /// A worn video tape, in the text's own color.
  vhs(custom: DivineTextLooks.vhs, takesColor: false),

  /// Letters wobbling like jelly.
  jelly(custom: DivineTextLooks.jelly, defaultColor: VineTheme.accentPink),

  /// Letters swaying under water among rising bubbles.
  underwater(
    custom: DivineTextLooks.underwater,
    defaultColor: VineTheme.accentBlue,
  ),

  /// Outlines flying out from behind the letters.
  zoomTrail(
    custom: DivineTextLooks.zoomTrail,
    defaultColor: VineTheme.accentPurple,
  ),

  /// Snow lying on the letters.
  snowedIn(
    custom: DivineTextLooks.snowedIn,
    defaultColor: VineTheme.accentBlue,
  ),

  /// Every letter hopping on its own, in the text's own color.
  dancing(custom: DivineTextLooks.dancing, takesColor: false),

  /// Glass in the text's own color that the video shows through.
  glass(custom: DivineTextLooks.glass, takesColor: false),

  /// A highlighter running over the text.
  marker(custom: DivineTextLooks.marker, defaultColor: VineTheme.accentYellow),

  /// Letters rattling through random ones until they lock in.
  scramble(custom: DivineTextLooks.scramble, defaultColor: VineTheme.vineGreen),

  /// Dark rock with glowing cracks.
  lava(custom: DivineTextLooks.lava, takesColor: false),

  /// Columns of code falling through dark letters.
  codeRain(custom: DivineTextLooks.codeRain, defaultColor: VineTheme.vineGreen),

  /// A laser burning the text in.
  laser(custom: DivineTextLooks.laser, defaultColor: VineTheme.likeRed),

  /// Letters in the dark with a light wandering over them.
  spotlight(
    custom: DivineTextLooks.spotlight,
    defaultColor: VineTheme.accentYellow,
  ),

  /// The split flaps of an old station board.
  splitFlap(
    custom: DivineTextLooks.splitFlap,
    defaultColor: VineTheme.accentYellow,
  ),

  /// Letters shaking on moving ground, in the text's own color.
  earthquake(custom: DivineTextLooks.earthquake, takesColor: false),

  /// The text bursting into shards, in its own color.
  shatter(custom: DivineTextLooks.shatter, takesColor: false),

  /// Letters spinning like coins, their back in the look's color.
  coinFlip(
    custom: DivineTextLooks.coinFlip,
    defaultColor: CoinFlipTextLook.gold,
  ),

  /// Letters knocking each other over, in the text's own color.
  domino(custom: DivineTextLooks.domino, takesColor: false),

  /// Letters swinging on strings in the look's color.
  onStrings(custom: DivineTextLooks.onStrings),

  /// Every letter cut out of another magazine.
  ransomNote(custom: DivineTextLooks.ransomNote, takesColor: false),

  /// A magnifying glass wandering over the text.
  magnifier(
    custom: DivineTextLooks.magnifier,
    defaultColor: VineTheme.accentOrange,
  ),

  /// Letters cut from a leopard's coat.
  leopard(custom: DivineTextLooks.leopard, defaultColor: LeopardTextLook.coat),

  /// Letters covered in small mirrors under colored light.
  discoBall(
    custom: DivineTextLooks.discoBall,
    defaultColor: VineTheme.accentPurple,
  ),

  /// Letters built from toy bricks that fall apart and back together.
  bricks(custom: DivineTextLooks.bricks, takesColor: false),

  /// Paper letters with watercolor running over them.
  watercolor(custom: DivineTextLooks.watercolor, takesColor: false),

  /// Someone spraying the text on, line by line.
  sprayPaint(
    custom: DivineTextLooks.sprayPaint,
    defaultColor: VineTheme.accentPink,
  ),

  /// The striped sunset of an eighties poster.
  synthwave(custom: DivineTextLooks.synthwave, takesColor: false),

  /// Letters dropping out of the line and back into it, in the text's own
  /// color.
  tumble(custom: DivineTextLooks.tumble, takesColor: false),

  /// The text crumbling into sand in the wind, in its own color.
  blownAway(custom: DivineTextLooks.blownAway, takesColor: false),

  /// A pair of googly eyes on every letter, in the text's own color.
  googlyEyes(custom: DivineTextLooks.googlyEyes, takesColor: false),

  /// Letters walking on two legs in the look's color.
  littleLegs(
    custom: DivineTextLooks.littleLegs,
    defaultColor: VineTheme.accentBlue,
  ),

  /// Bars in the look's color sliding over the words and off again.
  redacted(
    custom: DivineTextLooks.redacted,
    defaultColor: VineTheme.backgroundColor,
  ),

  /// Letters made of clouds in the look's color.
  clouds(custom: DivineTextLooks.clouds),

  /// Letter tiles of wood in the look's color, laid one by one.
  wordTiles(
    custom: DivineTextLooks.wordTiles,
    defaultColor: WordTilesTextLook.wood,
  ),

  /// A sparkler writing the text in light of the look's color.
  sparkler(
    custom: DivineTextLooks.sparkler,
    defaultColor: VineTheme.accentYellow,
  ),

  /// The height lines of a map, in the look's color, across the letters.
  contourLines(
    custom: DivineTextLooks.contourLines,
    defaultColor: VineTheme.vineGreen,
  ),

  /// Reels of a slot machine with letters in the look's color.
  slotMachine(
    custom: DivineTextLooks.slotMachine,
    defaultColor: VineTheme.likeRed,
  ),

  /// Kernels bursting into the letters, in puffs of the look's color.
  popcorn(
    custom: DivineTextLooks.popcorn,
    defaultColor: PopcornTextLook.butter,
  ),

  /// A whirlwind in the look's color carrying the letters off and back.
  whirlwind(custom: DivineTextLooks.whirlwind),

  /// Letters floating down on parachutes striped in the look's color.
  parachutes(
    custom: DivineTextLooks.parachutes,
    defaultColor: VineTheme.accentPink,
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
