// ignore_for_file: public_member_api_docs, Icon names are self-documenting

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_graphics/vector_graphics.dart';

/// Icon names from the Divine design system icon set.
///
/// Each value maps to an SVG asset in `assets/icon/`.
enum DivineIconName {
  /// The last frame with an arrow back to the first: aligning where the video
  /// loops.
  alignLoop('align_loop'),
  androidLogo('AndroidLogo'),

  /// A ball bouncing along its arc: layer animation.
  animation('animation'),
  appleLogo('AppleLogo'),

  /// Apple's logo mark: the Sign in with Apple button.
  appleSignIn('apple_sign_in'),
  arrowArcLeft('arrow_arc_left'),
  arrowArcRight('arrow_arc_right'),
  arrowBendDownLeft('arrow_bend_down_left'),
  arrowBendDownRight('arrow_bend_down_right'),
  arrowBendUpLeft('arrow_bend_up_left'),
  arrowBendUpRight('arrow_bend_up_right'),
  arrowClockwise('ArrowClockwise'),
  arrowCounterClockwise('arrow_counter_clockwise'),
  arrowDown('arrow_down'),
  arrowDownLeft('arrow_down_left'),
  arrowDownRight('arrow_down_right'),
  arrowFatDown('arrow_fat_down'),
  arrowFatLineDown('arrow_fat_line_down'),
  arrowFatLineUp('arrow_fat_line_up'),
  arrowFatLinesDown('arrow_fat_lines_down'),
  arrowFatLinesUp('arrow_fat_lines_up'),
  arrowFatUp('arrow_fat_up'),
  arrowLeft('arrow_left'),
  arrowRight('arrow_right'),
  arrowUp('arrow_up'),
  arrowUUpLeft('arrow_uup_left'),
  arrowUUpRight('arrow_uup_right'),
  arrowUpLeft('arrow_up_left'),
  arrowUpRight('arrow_up_right'),
  arrowsClockwise('arrows_clockwise'),
  arrowsCounterClockwise('arrows_counter_clockwise'),

  /// A key pointing left with a cross in it: deleting the character before
  /// the cursor, on a panel that stands in for the keyboard.
  backspace('backspace'),
  bellSimple('bell_simple'),

  /// Bluesky's butterfly mark: a verified Bluesky account.
  blueskyLogo('bluesky_logo'),

  /// A filled bookmark: the playhead sits on this marker, and a tap removes it.
  bookmarkFill('bookmark_fill'),
  bookmarkPlus('bookmark_plus'),
  bookmarkSimple('bookmark_simple'),
  bracketsAngle('brackets_angle'),
  bug('bug'),
  bugFill('bug_fill'),

  /// A calendar with a marked day: when a post goes out.
  calendar('calendar'),
  camera('camera'),
  cameraPlus('cameraPlus'),
  cameraRetro('retro-camera'),
  cameraRotate('camera_rotate'),
  cameraSlash('camera_slash'),
  caretDown('CaretDown'),
  caretDownFill('caret_down_fill'),
  caretDownDuo('caret_down_duo'),
  caretLeft('CaretLeft'),
  caretRight('caret_right'),
  caretUp('caret_up'),
  chat('chat'),
  chatCircle('chat_circle'),
  chatCircleFill('chat_circle_fill'),

  /// A sound wave in a speech bubble: a voice effect.
  chatCircleWaveform('chat_circle_waveform'),
  chatDuo('chat_duo'),
  chatTeardrop('chat_teardrop'),
  chats('chats'),
  chatsCircle('chats_circle'),
  chatsTeardrop('chats_teardrop'),
  check('Check'),
  checkboxSelected('checkbox_selected'),
  checkCircle('check_circle'),
  checks('checks'),
  circleDuo('circle_duo'),
  circlesThree('circles_three'),
  clipboard('clipboard'),

  /// A frame with a bar at its end: the last frame of a shot.
  clipEnd('clip_end'),
  clockCountdown('clock_countdown'),
  clockCountdown10('clock_countdown_10'),
  clockCountdown3('clock_countdown_3'),

  /// A clock whose hands turn back: videos watched earlier.
  clockCounterClockwise('clock_counter_clockwise'),
  closedCaptioning('closed_captioning'),
  closedCaptioningFill('closed_captioning_fill'),

  /// Three overlapping circles, as colors of light mix: the filters.
  colorCircles('color_circles'),

  /// A frame split diagonally into a color and a checkerboard: the color mask,
  /// which turns one color in a clip or the camera picture transparent.
  colorMask('color_mask'),
  compass('compass'),
  copy('copy'),
  copyNpub('copy_npub'),
  copySimple('copy_simple'),
  copySimpleFill('copy_simple_fill'),

  /// Four corners pointing outward: open a video full screen.
  cornersOut('corners_out'),
  cropSquare('crop_square'),
  cropPortrait('crop_portrait'),

  /// Crop marks with a turning arrow: the Transform tool, which crops,
  /// rotates, and flips a clip or a frame.
  cropRotate('crop_rotate'),

  /// An outline crosshair: following a point, as the video editor's Track
  /// action pins a layer to a moving object.
  crosshair('crosshair'),

  /// A dollar sign: Cash App, whose own mark is one.
  currencyDollar('currency_dollar'),

  /// A clip lifted out of its track: detaching it from the timeline.
  detachClip('detach_clip'),
  diamond('diamond'),
  diamondFill('diamond_fill'),

  /// Discord's mark: a verified Discord account.
  discordLogo('discord_logo'),
  divineMark('divine_mark'),

  /// Six dots in two columns: the handle that drags a row into place.
  dotsSixVertical('dots_six_vertical'),
  dotsThree('DotsThree'),
  dotsThreeCircle('dots_three_circle'),
  dotsThreeCircleDuo('dots_three_circle_duo'),
  dotsThreeDuo('dots_three_duo'),
  dotsThreeVertical('dots_three_vertical'),
  downloadSimple('download_simple'),
  dropHalf('drop_half'),
  envelope('envelope'),
  envelopeSimple('envelope_simple'),
  envelopeSimplePlus('envelope_simple_plus'),

  /// Bars of different heights standing side by side, for an audio
  /// visualizer.
  equalizer('equalizer'),
  eye('eye'),
  eyeSlash('eye_slash'),

  /// A pipette, for picking a color off what is on screen.
  eyedropper('eyedropper'),

  /// A strength that rises, holds and falls again: fading an effect in at the
  /// start of its window and out at its end.
  fadeInOut('fade_in_out'),
  faders('faders'),
  fadersHorizontal('faders_horizontal'),

  /// A blank page with a folded corner: a file that is not a photo, a video
  /// or audio.
  file('file'),
  filmSlate('FilmSlate'),
  fingerprint('fingerprint'),

  /// A span with end marks over a row of clips: trimming the clips so the
  /// video ends where a sound does.
  fitClips('fit_clips'),
  flag('flag'),
  flipHorizontal('flip_horizontal'),
  follow('Icon-Follow'),

  /// The check glyph of the follow badge, exported from the Figma component
  /// with the 20dp disc as its box, so it lands where the design puts it.
  followCheck('follow_check'),

  /// The plus glyph of the follow badge, exported like [followCheck].
  followPlus('follow_plus'),
  folderOpen('folder_open'),
  funnelSimple('funnel_simple'),

  /// A speedometer: a clip's playback speed.
  gauge('gauge'),
  gear('gear'),
  gearSix('gear_six'),
  ghost('Ghost'),
  gif('gif'),

  /// GitHub's mark: a verified GitHub account.
  githubLogo('github_logo'),
  globe('Globe'),

  /// Google's four-colour G: the Sign in with Google button. Render it
  /// untinted, since Google's brand rules forbid recolouring it.
  googleSignIn('google_sign_in'),
  graph('graph'),
  gridNine('GridNine'),
  handPointing('hand_pointing'),

  /// A number sign: the hashtags of a post.
  hash('hash'),
  headphones('headphones'),
  heart('heart'),
  heartFill('heart_fill'),
  heartDuo('heart_duo'),

  /// An hourglass: when a post expires.
  hourglass('hourglass'),
  house('house'),
  houseSimple('house_simple'),
  image('image'),
  images('images'),
  imagesSquare('imagesSquare'),

  /// An infinity loop: Boomerang, which plays a clip forward and then
  /// backward.
  infinity('infinity'),
  info('info'),

  /// Instagram's camera glyph: sharing a video to Instagram.
  instagramLogo('instagram_logo'),

  /// Instagram's camera glyph, filled: the platform beside other filled logos.
  instagramLogoFill('instagram_logo_fill'),

  /// Two overlapping circles with their overlap filled: two pictures
  /// combined, as the video editor's Blend action mixes a layer with the
  /// video beneath it.
  intersect('intersect'),
  key('key'),

  /// A keyboard with a row of keys over a space bar: back to typing, where
  /// an emoji panel stood in for the keyboard.
  keyboard('keyboard'),

  /// A light bulb: what inspired a post.
  lightbulb('lightbulb'),
  lightning('lightning'),
  lightningA('lightning_a'),
  lightningSlash('lightning_slash'),
  linkSimple('linkSimple'),
  list('list'),
  listBullets('list_bullets'),

  /// Check marks beside lines of a list: picking items in a list to act on.
  listChecks('list_checks'),
  listDashes('list_dashes'),
  listNumbers('list_numbers'),
  listPlus('list_plus'),
  lockSimple('lock_simple'),
  logo('logo'),

  /// Mastodon's mark: a verified Mastodon account.
  mastodonLogo('mastodon_logo'),

  /// A round medal with a notched ribbon for creator-awarded badges.
  medal('medal'),
  menu('menu'),
  microphone('microphone'),

  /// A microphone struck through: the microphone is muted.
  microphoneSlash('microphone_slash'),
  minus('minus'),
  moreHoriz('more_horiz'),

  /// Blocks of different strength: hiding an area behind pixels or a blur.
  mosaic('mosaic'),
  musicNote('music_note'),
  musicNotes('music_notes'),
  musicNotesSimple('music_notes_simple'),
  paintBrush('paint_brush'),
  paintBucket('paint_bucket'),
  paperPlane('paper_plane'),
  paperPlaneRight('paper_plane_right'),
  paperPlaneTilt('paper_plane_tilt'),

  /// Patreon's mark: a creator's Patreon link.
  patreonLogo('patreon_logo'),
  pause('pause'),
  pauseFill('pause_fill'),
  pauseCircle('pause_circle'),
  pauseCircleFill('pause_circle_fill'),

  /// PayPal's double P: a creator's PayPal link.
  paypalLogo('paypal_logo'),
  pencilSimple('pencil_simple'),
  pencilSimpleLine('pencil_simple_line'),
  pencilSimpleLineDuo('pencil_simple_line_duo'),

  /// A small frame overlapping a larger one: dual-camera capture, the
  /// second camera shown and recorded picture-in-picture.
  pictureInPicture('picture_in_picture'),
  play('play'),
  playFill('play_fill'),
  playCircle('play_circle'),
  playCircleFill('play_circle_fill'),
  playbackModeOff('playback_mode_off'),
  playbackModeOn('playback_mode_on'),
  playlist('playlist'),
  plus('plus'),
  prohibit('prohibit'),
  prohibitInset('prohibitInset'),

  /// The filled pin glyph from the profile pinned-video badge in Figma,
  /// exported without its drop-shadow filter because `flutter_svg` cannot
  /// render one.
  pushPin('push_pin'),
  question('question'),
  queue('queue'),

  /// A clip set down into a track: putting it back on the timeline.
  reattachClip('reattach_clip'),
  repeat('repeat'),
  removeLastClip('undo'),
  repeatDuo('repeat_duo'),

  /// Two triangles pointing left: playing a clip backwards.
  rewind('rewind'),
  save('save'),
  scissors('scissors'),
  scribble('scribble'),

  /// A badge with a scalloped edge, like a "New!" sticker: the newest
  /// first.
  seal('seal'),
  sealCheck('seal_check'),
  sealCheckFill('seal_check_fill'),
  sealWarning('seal_warning'),
  search('search'),
  selection('selection'),

  /// A check in a dashed selection frame: selecting several items.
  selectionCheck('selection_check'),
  selectionFill('selection_fill'),

  /// Two layers lying apart: separate a drawing into its strokes.
  separate('separate'),

  /// A circle cut out of a frame: showing an item only inside a shape.
  shapeMask('shape_mask'),
  share('share'),
  shareFat('share_fat'),
  shareFatDuo('share_fat_duo'),
  shareNetwork('share_network'),
  shareNetworkFilled('share_network_filled'),
  shieldCheck('shield_check'),

  /// A star with a trail: the effects.
  shootingStar('shooting_star'),
  signIn('sign_in'),
  signOut('sign_out'),
  skull('skull'),
  sliders('sliders'),
  slidersHorizontal('sliders_horizontal'),

  /// A smiling face: picking an emoji.
  smiley('smiley'),

  /// A snowflake: freezing a frame.
  snowflake('snowflake'),

  /// A four-pointed star with two small crosses: AI, recommendations and
  /// highlights. Not a fallback for a control no icon fits; add a new one.
  sparkle('sparkle'),
  speakerHigh('speaker_high'),

  /// A speaker with an arrow down: a sound that gets quieter while someone
  /// talks.
  speakerLower('speaker_lower'),
  speakerSimpleHigh('speaker_simple_high'),
  speakerSimpleSlash('speaker_simple_slash'),
  speakerSimpleX('speaker_simple_x'),
  spinner('spinner'),
  squareDuo('square_duo'),
  squareFill('square_fill'),
  squaresFour('squares_four'),

  /// A frame held level between motion arcs: camera stabilization.
  stabilization('stabilization'),
  stackSimple('stack_simple'),

  /// A five-pointed star outline: add to favourites.
  star('star'),

  /// A filled five-pointed star: a favourite, or remove from favourites.
  starFill('star_fill'),
  sticker('sticker'),
  sun('sun'),
  sunDim('sun_dim'),

  /// A half-filled sun: adjusting brightness, contrast and the like.
  sunHalf('sun_half'),

  /// Telegram's paper plane mark: a verified Telegram account.
  telegramLogo('telegram_logo'),
  television('television'),
  textAa('text_aa'),

  /// A capital A over a line: formatting the letters of a text.
  textAUnderline('text_a_underline'),
  textAlignCenter('text_align_center'),
  textAlignLeft('text_align_left'),
  textAlignRight('text_align_right'),
  textBgHighlight('text_bg_highlight'),
  textBgNone('text_bg_none'),
  textBgSolid('text_bg_solid'),
  textBgTransparent('text_bg_transparent'),
  textBold('text_b'),
  textItalic('text_italic'),
  textStrikethrough('text_strikethrough'),

  /// A capital T with serifs: the title of a post.
  textT('text_t'),
  textUnderline('text_underline'),

  /// Two capital As: text drawn in capital letters.
  textUppercase('text_uppercase'),

  /// TikTok's musical note: the platform.
  tiktokLogo('tiktok_logo'),

  /// A playhead over a clip: the editor's timeline.
  timeline('timeline'),
  timer('timer'),
  timer3('timer_3'),
  timer5('timer_5'),
  timer10('timer_10'),
  trash('trash'),
  trashSimple('trash_simple'),

  /// A play button set in a tray: watched videos kept on the device, as the
  /// video cache.
  trayPlay('tray_play'),
  trendUp('trend_up'),
  user('user'),
  userCheck('userCheck'),
  userCircle('userCircle'),
  userFocus('user_focus'),
  userMinus('userMinus'),
  userPlus('userPlus'),
  users('users'),
  videoCamera('video_camera'),

  /// A video camera with its lens open: recording a new video.
  videoCreation('video_creation'),

  /// A video with a half-drawn progress bar: an unfinished draft.
  videoDraft('video_draft'),

  /// An upright video between the corners of the screen: from the editor's
  /// timeline back to the large video.
  videoFullscreen('video_fullscreen'),
  warning('warning'),
  warningCircle('warning_circle'),
  waveform('waveform'),
  x('close'),

  /// X's mark, the social platform. For a close button use [x].
  xLogo('x_logo'),

  /// YouTube's play button: the platform.
  youtubeLogo('youtube_logo');

  const DivineIconName(this.fileName);

  /// The SVG file name (without extension) in the assets/icon directory.
  final String fileName;

  /// The full asset path for this icon.
  String get assetPath => 'assets/icon/$fileName.svg';

  /// Precompiled artwork bundled by the `divine_ui` package.
  String get vectorAssetPath => 'assets/icons/$fileName.vec';
}

/// An icon widget that renders SVG icons from the Divine design system.
///
/// [DivineIcon] loads precompiled vector artwork at the specified [size],
/// with an optional [color] tint.
///
/// Example usage:
/// ```dart
/// DivineIcon(
///   icon: DivineIconName.caretLeft,
///   size: 24,
///   color: VineTheme.onSurface,
/// )
/// ```
class DivineIcon extends StatelessWidget {
  /// Creates a Divine design system icon.
  const DivineIcon({
    required this.icon,
    this.size = 24,
    this.color,
    super.key,
  });

  /// The icon to display.
  final DivineIconName icon;

  /// The size of the icon (width and height). Defaults to 24.
  final double size;

  /// The color to apply to the icon. If null, uses the icon's original colors.
  final Color? color;

  /// Upper bound on how far [size] grows with the system text scale.
  ///
  /// Icons track the text scale so they stay proportional to the labels
  /// they sit next to, but unbounded growth breaks tight layouts — at the
  /// 2.0x platform maximum a 24px icon would render at 48px and overflow
  /// narrow rows. Callers must not pre-scale [size]; this widget owns it.
  static const maxScaleFactor = 1.3;

  /// Applies the system text scale to [size], capped at [maxScaleFactor].
  ///
  /// Use this for icon-sized chrome that [DivineIcon] does not render
  /// itself — a raw [Icon] or `SvgPicture`, a spinner standing in for an
  /// icon, or a tap target sized off one — so it grows on the same curve
  /// and stops at the same bound as the icons beside it.
  ///
  /// Do **not** use it on a [size] passed to [DivineIcon]: that scales the
  /// value twice, squaring the factor.
  static double scaleSize(BuildContext context, double size) =>
      MediaQuery.textScalerOf(
        context,
      ).clamp(maxScaleFactor: maxScaleFactor).scale(size);

  @override
  Widget build(BuildContext context) {
    final dimension = scaleSize(context, size);

    // Bundled icons must not enter SvgAssetLoader's worker-isolate UTF-8
    // decoder: that path can terminate the process with EXC_BAD_ACCESS.
    return SvgPicture(
      AssetBytesLoader(icon.vectorAssetPath, packageName: 'divine_ui'),
      width: dimension,
      height: dimension,
      colorFilter: color != null
          ? ColorFilter.mode(color!, BlendMode.srcIn)
          : null,
    );
  }
}
