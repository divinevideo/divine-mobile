import 'package:divine_text_looks/src/breathe_text_look.dart';
import 'package:divine_text_looks/src/chrome_text_look.dart';
import 'package:divine_text_looks/src/comic_text_look.dart';
import 'package:divine_text_looks/src/dancing_text_look.dart';
import 'package:divine_text_looks/src/drip_text_look.dart';
import 'package:divine_text_looks/src/echo_text_look.dart';
import 'package:divine_text_looks/src/eclipse_text_look.dart';
import 'package:divine_text_looks/src/fill_up_text_look.dart';
import 'package:divine_text_looks/src/fire_text_look.dart';
import 'package:divine_text_looks/src/flicker_text_look.dart';
import 'package:divine_text_looks/src/glass_text_look.dart';
import 'package:divine_text_looks/src/gold_text_look.dart';
import 'package:divine_text_looks/src/hollow_text_look.dart';
import 'package:divine_text_looks/src/hologram_text_look.dart';
import 'package:divine_text_looks/src/jelly_text_look.dart';
import 'package:divine_text_looks/src/marker_text_look.dart';
import 'package:divine_text_looks/src/pixel_text_look.dart';
import 'package:divine_text_looks/src/rainbow_text_look.dart';
import 'package:divine_text_looks/src/scramble_text_look.dart';
import 'package:divine_text_looks/src/snowed_in_text_look.dart';
import 'package:divine_text_looks/src/underwater_text_look.dart';
import 'package:divine_text_looks/src/vhs_text_look.dart';
import 'package:divine_text_looks/src/wave_text_look.dart';
import 'package:divine_text_looks/src/zoom_trail_text_look.dart';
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

  /// A neon tube with a loose contact.
  static const flicker = FlickerTextLook();

  /// Dark letters in front of a light circling behind them.
  static const eclipse = EclipseTextLook();

  /// A see-through projection with running scanlines.
  static const hologram = HologramTextLook();

  /// Flames licking up from every edge of the letters.
  static const fire = FireTextLook();

  /// Polished gold with a glint wandering across it.
  static const gold = GoldTextLook();

  /// Empty letters that color rises in like water.
  static const fillUp = FillUpTextLook();

  /// Wet paint running down from the letters.
  static const drip = DripTextLook();

  /// The coarse pixels of an old video game.
  static const pixel = PixelTextLook();

  /// Halftone dots, a thick black outline and a hard shadow.
  static const comic = ComicTextLook();

  /// A worn video tape with split colors and a torn band.
  static const vhs = VhsTextLook();

  /// Letters that wobble like jelly until they stand still.
  static const jelly = JellyTextLook();

  /// Letters swaying under water while bubbles rise.
  static const underwater = UnderwaterTextLook();

  /// Outlines of the letters flying towards the viewer.
  static const zoomTrail = ZoomTrailTextLook();

  /// Snow lying on the letters while flakes fall.
  static const snowedIn = SnowedInTextLook();

  /// Every letter hops and tilts on its own.
  static const dancing = DancingTextLook();

  /// Letters cut from glass that the video shows through.
  static const glass = GlassTextLook();

  /// A highlighter running over the text, line by line.
  static const marker = MarkerTextLook();

  /// Letters rattling through others until they lock in.
  static const scramble = ScrambleTextLook();

  /// Every look Divine draws itself.
  static const List<CustomTextLayerEffect> all = [
    hollow,
    echo,
    chrome,
    wave,
    rainbow,
    breathe,
    flicker,
    eclipse,
    hologram,
    fire,
    gold,
    fillUp,
    drip,
    pixel,
    comic,
    vhs,
    jelly,
    underwater,
    zoomTrail,
    snowedIn,
    dancing,
    glass,
    marker,
    scramble,
  ];

  /// Registers [all], so the editor, its previews and exports draw them.
  ///
  /// Idempotent. Must run before a saved layer that uses one is drawn,
  /// which is why app startup calls it.
  static void register() {
    all.forEach(TextLayerEffect.registerCustom);
  }
}
