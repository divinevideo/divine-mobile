import 'package:divine_text_looks/src/blown_away_text_look.dart';
import 'package:divine_text_looks/src/breathe_text_look.dart';
import 'package:divine_text_looks/src/bricks_text_look.dart';
import 'package:divine_text_looks/src/chrome_text_look.dart';
import 'package:divine_text_looks/src/clouds_text_look.dart';
import 'package:divine_text_looks/src/code_rain_text_look.dart';
import 'package:divine_text_looks/src/coin_flip_text_look.dart';
import 'package:divine_text_looks/src/comic_text_look.dart';
import 'package:divine_text_looks/src/contour_lines_text_look.dart';
import 'package:divine_text_looks/src/dancing_text_look.dart';
import 'package:divine_text_looks/src/disco_ball_text_look.dart';
import 'package:divine_text_looks/src/domino_text_look.dart';
import 'package:divine_text_looks/src/drip_text_look.dart';
import 'package:divine_text_looks/src/earthquake_text_look.dart';
import 'package:divine_text_looks/src/echo_text_look.dart';
import 'package:divine_text_looks/src/eclipse_text_look.dart';
import 'package:divine_text_looks/src/fill_up_text_look.dart';
import 'package:divine_text_looks/src/fire_text_look.dart';
import 'package:divine_text_looks/src/flicker_text_look.dart';
import 'package:divine_text_looks/src/glass_text_look.dart';
import 'package:divine_text_looks/src/gold_text_look.dart';
import 'package:divine_text_looks/src/googly_eyes_text_look.dart';
import 'package:divine_text_looks/src/hollow_text_look.dart';
import 'package:divine_text_looks/src/hologram_text_look.dart';
import 'package:divine_text_looks/src/jelly_text_look.dart';
import 'package:divine_text_looks/src/laser_text_look.dart';
import 'package:divine_text_looks/src/lava_text_look.dart';
import 'package:divine_text_looks/src/leopard_text_look.dart';
import 'package:divine_text_looks/src/little_legs_text_look.dart';
import 'package:divine_text_looks/src/magnifier_text_look.dart';
import 'package:divine_text_looks/src/marker_text_look.dart';
import 'package:divine_text_looks/src/on_strings_text_look.dart';
import 'package:divine_text_looks/src/parachutes_text_look.dart';
import 'package:divine_text_looks/src/pixel_text_look.dart';
import 'package:divine_text_looks/src/popcorn_text_look.dart';
import 'package:divine_text_looks/src/rainbow_text_look.dart';
import 'package:divine_text_looks/src/ransom_note_text_look.dart';
import 'package:divine_text_looks/src/redacted_text_look.dart';
import 'package:divine_text_looks/src/scramble_text_look.dart';
import 'package:divine_text_looks/src/shatter_text_look.dart';
import 'package:divine_text_looks/src/slot_machine_text_look.dart';
import 'package:divine_text_looks/src/snowed_in_text_look.dart';
import 'package:divine_text_looks/src/sparkler_text_look.dart';
import 'package:divine_text_looks/src/split_flap_text_look.dart';
import 'package:divine_text_looks/src/spotlight_text_look.dart';
import 'package:divine_text_looks/src/spray_paint_text_look.dart';
import 'package:divine_text_looks/src/synthwave_text_look.dart';
import 'package:divine_text_looks/src/tumble_text_look.dart';
import 'package:divine_text_looks/src/underwater_text_look.dart';
import 'package:divine_text_looks/src/vhs_text_look.dart';
import 'package:divine_text_looks/src/watercolor_text_look.dart';
import 'package:divine_text_looks/src/wave_text_look.dart';
import 'package:divine_text_looks/src/whirlwind_text_look.dart';
import 'package:divine_text_looks/src/word_tiles_text_look.dart';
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

  /// Dark rock with glowing cracks.
  static const lava = LavaTextLook();

  /// Columns of code falling through dark letters.
  static const codeRain = CodeRainTextLook();

  /// A laser burns the text in, line by line.
  static const laser = LaserTextLook();

  /// Letters in the dark with a light wandering over them.
  static const spotlight = SpotlightTextLook();

  /// The split flaps of an old station board.
  static const splitFlap = SplitFlapTextLook();

  /// Letters shaking on moving ground until it rests.
  static const earthquake = EarthquakeTextLook();

  /// The text bursts into shards and comes back together.
  static const shatter = ShatterTextLook();

  /// Letters spinning around like coins, one after the other.
  static const coinFlip = CoinFlipTextLook();

  /// Letters knocking each other over and standing up again.
  static const domino = DominoTextLook();

  /// Letters swinging on strings.
  static const onStrings = OnStringsTextLook();

  /// Every letter cut out of another magazine.
  static const ransomNote = RansomNoteTextLook();

  /// A magnifying glass wandering over the text.
  static const magnifier = MagnifierTextLook();

  /// Letters cut from a leopard's coat.
  static const leopard = LeopardTextLook();

  /// Letters covered in small mirrors that catch the light.
  static const discoBall = DiscoBallTextLook();

  /// Letters built from toy bricks that fall apart and back together.
  static const bricks = BricksTextLook();

  /// Paper letters with watercolor running over them.
  static const watercolor = WatercolorTextLook();

  /// Someone sprays the text on, line by line.
  static const sprayPaint = SprayPaintTextLook();

  /// The striped sunset of an eighties poster.
  static const synthwave = SynthwaveTextLook();

  /// Letters dropping out of the line and back into it.
  static const tumble = TumbleTextLook();

  /// The text crumbles into sand that the wind carries off.
  static const blownAway = BlownAwayTextLook();

  /// Every letter has a pair of googly eyes.
  static const googlyEyes = GooglyEyesTextLook();

  /// Every letter walks on two little legs.
  static const littleLegs = LittleLegsTextLook();

  /// Bars slide over the words and off again.
  static const redacted = RedactedTextLook();

  /// Letters made of clouds that slowly swell.
  static const clouds = CloudsTextLook();

  /// The text laid letter by letter in wooden tiles.
  static const wordTiles = WordTilesTextLook();

  /// A sparkler writes the text in light, line by line.
  static const sparkler = SparklerTextLook();

  /// The height lines of a hiking map running across the letters.
  static const contourLines = ContourLinesTextLook();

  /// Reels of a slot machine that stop at the right letters.
  static const slotMachine = SlotMachineTextLook();

  /// Kernels of corn that burst into the letters.
  static const popcorn = PopcornTextLook();

  /// A whirlwind carries the letters off and sets them down again.
  static const whirlwind = WhirlwindTextLook();

  /// Letters floating down into the line on parachutes.
  static const parachutes = ParachutesTextLook();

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
    lava,
    codeRain,
    laser,
    spotlight,
    splitFlap,
    earthquake,
    shatter,
    coinFlip,
    domino,
    onStrings,
    ransomNote,
    magnifier,
    leopard,
    discoBall,
    bricks,
    watercolor,
    sprayPaint,
    synthwave,
    tumble,
    blownAway,
    googlyEyes,
    littleLegs,
    redacted,
    clouds,
    wordTiles,
    sparkler,
    contourLines,
    slotMachine,
    popcorn,
    whirlwind,
    parachutes,
  ];

  /// Registers [all], so the editor, its previews and exports draw them.
  ///
  /// Idempotent. Must run before a saved layer that uses one is drawn,
  /// which is why app startup calls it.
  static void register() {
    all.forEach(TextLayerEffect.registerCustom);
  }
}
