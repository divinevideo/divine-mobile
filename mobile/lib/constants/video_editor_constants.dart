import 'dart:math' as math;

import 'package:divine_camera/divine_camera.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/models/video_editor/adjust_color_controls.dart';
import 'package:openvine/models/video_editor/audio_visualizer_look.dart';
import 'package:openvine/models/video_editor/metadata_size_limit.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

/// A text font with its style getter.
typedef TextFont = TextStyle Function({double? fontSize, Color? color});

/// An editor text-overlay font: the google_fonts tear-off that registers it,
/// paired with the family name it is published under ("Shadows Into Light").
///
/// The name is written out rather than read back from `GoogleFonts.asMap()`.
/// That map is a const map over the whole google_fonts catalogue, so any
/// reference to it retains all ~1700 font descriptors and defeats the
/// package's per-font tree shaking — worth 6.6 MiB of `main.dart.js`, which
/// pushed the web bundle past Cloudflare Pages' 25 MiB per-file limit (#9269).
///
/// [category] is the section the font pickers list it under.
typedef EditorTextFont = ({
  TextFont font,
  String familyName,
  EditorFontCategory category,
});

/// The sections the font pickers group the editor fonts into, declared in the
/// order the pickers show them.
enum EditorFontCategory {
  /// Neutral sans serif faces.
  sans,

  /// Heavy display faces made for a big title.
  headline,

  /// Script, brush and handwriting faces.
  script,

  /// Serif faces.
  serif,

  /// Faces with a built-in outline, shade or texture.
  effect,

  /// Monospaced, typewriter, pixel and futuristic faces.
  mono,

  /// Faces tied to a mood or occasion: horror, holiday, blackletter.
  themed,

  /// Faces built for a non-Latin script, which also carry Latin.
  otherScripts,
}

/// Constants for the video editor feature.
class VideoEditorConstants {
  /// Key used to identify autosaved drafts in storage.
  static const String autoSaveId = 'draft_autosave';

  /// Prefix key used to identify drafts being published in storage.
  static const String publishPrefixId = 'draft_publish';

  /// Unique history key for clip items.
  static const String clipsStateHistoryKey = 'clips';

  /// Unique history key for audio items.
  static const String audioStateHistoryKey = 'audio';

  /// Unique history key for the ids of the dual-camera takes whose
  /// picture-in-picture layer the session placed.
  static const String placedSecondaryCameraTakesStateHistoryKey =
      'placedSecondaryCameraTakes';

  /// Unique history key for the ids of the clips whose recorded look the
  /// session placed as a filter and an Adjust set.
  static const String placedCaptureLooksStateHistoryKey = 'placedCaptureLooks';

  /// Unique history key for timeline marker positions.
  static const String timelineMarkersStateHistoryKey = 'timelineMarkers';

  /// Unique history key for where a 60s recording is cut into its parts,
  /// in milliseconds of the rendered video.
  static const String seriesCutsStateHistoryKey = 'seriesCuts';

  /// Unique history key for the caption track (burn-in flag, preset,
  /// language, custom style, cues).
  static const String captionsStateHistoryKey = 'captions';

  /// Unique history key for the video effects (glitch, VHS, pixelate), each
  /// stored as `EditorVideoEffect.toMap()`: the effect's own fields plus the
  /// id the timeline addresses it by.
  static const String effectsStateHistoryKey = 'effects';

  /// `Layer.meta` key marking a layer as a burned-in caption cue.
  ///
  /// Caption cue layers are real editor layers (so preview, export, undo and
  /// drafts work unchanged) but are bucketed into the timeline's captions
  /// strip instead of the layer strip, and edited through the captions editor
  /// rather than the generic text editor.
  static const String captionCueMetaKey = 'divineCaptionCue';

  /// `Layer.meta` key carrying the caption cue's stable id.
  static const String captionCueIdMetaKey = 'divineCaptionCueId';

  /// Shortest a caption cue may be trimmed; below this reading is impossible.
  static const Duration minCaptionCueDuration = Duration(milliseconds: 200);

  /// How long the "Style copied" confirmation shows. It floats over the
  /// timeline's action bar, so it clears quickly for the Paste style or
  /// Select tap that usually follows.
  static const Duration styleCopiedSnackBarDuration = Duration(
    milliseconds: 1500,
  );

  /// `TuneAdjustmentMatrix.meta` key grouping the adjustments produced by one
  /// tune-editor session into a single timeline "set" (one bar per set, sharing
  /// a time window).
  static const String tuneSetIdMetaKey = 'tuneSetId';

  /// `TuneAdjustmentMatrix.meta` key recording the adjustment kind
  /// (`brightness`, `contrast`, …) so its label / toMatrix can be resolved
  /// after the matrix is given a unique per-instance id.
  static const String tuneKindMetaKey = 'tuneKind';

  /// Maximum combined UTF-8 byte size allowed for video metadata
  /// (title, description, and tags).
  static const int maxMetadataBytes = maxVideoMetadataBytes;

  /// Maximum number of collaborators allowed per video.
  static const int maxCollaborators = 5;

  /// Maximum creators one video may credit as "Inspired By".
  ///
  /// Matches [maxCollaborators]: both are lists of people the author
  /// attributes, and both become p-tags on the published event.
  static const int maxInspiredByCreators = 5;

  /// Whether to enforce the tag limit in the UI.
  static const bool enableTagLimit = false;

  /// Maximum recording duration for videos.
  ///
  /// Also the longest a single post plays: a longer 60s recording goes out
  /// as a series of parts no longer than this, see [seriesMaxDuration].
  static const maxDuration = Duration(seconds: 6, milliseconds: 300);

  /// The longest recording the 60s mode takes. It is posted as a series
  /// whose episodes are parts of at most [maxDuration], cut where the user
  /// placed the cuts or every [seriesPartDuration] by default.
  static const seriesMaxDuration = Duration(seconds: 60);

  /// How much longer than its episodes the one video of a published series
  /// may become in the editor, for a clip or still added to it.
  static const seriesVideoEditHeadroom = Duration(minutes: 1);

  /// How often a 60s recording is cut by default: a full minute makes ten
  /// parts of the same length, where cutting at [maxDuration] would leave a
  /// short tenth part. The last part takes the rest, up to [maxDuration].
  static const seriesPartDuration = Duration(seconds: 6);

  /// The shortest part a series posts: a cut closer than this to another is
  /// dropped, and a last part this short shares the time of the part before
  /// it instead, so no episode plays as a glitch.
  static const seriesMinPartDuration = Duration(milliseconds: 500);

  /// The most a stabilized clip zooms in to hide the borders that steadying
  /// exposes (#9847). Design asked for 10–15 %; where a clip would need more,
  /// it keeps some shake rather than being cropped deeper.
  static const double stabilizationMaxZoom = 1.15;

  /// How far past its visible part on both sides a stabilization renders a
  /// clip, so the trim handles can still be moved afterwards. As long as
  /// [maxDuration], so a clip recorded in the app is rendered whole and only a
  /// long imported one is cut.
  static const Duration stabilizationMargin = maxDuration;

  /// How far the playhead may be from a layer keyframe for the editor to
  /// treat it as on that keyframe: one frame at 30 fps.
  ///
  /// A seek lands on the frame the player delivers, a few milliseconds off the
  /// time asked for; without the slack, moving a layer right after jumping to
  /// a keyframe would add a second keyframe next to it instead of changing it.
  static const keyframeTolerance = Duration(microseconds: 33334);

  /// One cycle of a looping wiggle, a hop and a pulse when first picked: a
  /// wiggle swings like a pendulum, a hop lands and takes off again, a pulse
  /// breathes slower than either.
  static const loopWiggleCycle = Duration(milliseconds: 600);
  static const loopBounceCycle = Duration(milliseconds: 700);
  static const loopPulseCycle = Duration(seconds: 1);

  /// One turn of a looping spin when first picked: about a record's pace.
  static const loopSpinCycle = Duration(milliseconds: 1800);

  /// How far a flip turns a layer when first picked: a quarter turn, so it
  /// comes in edge-on and turns to face the viewer, or turns away until it
  /// is gone.
  static const defaultFlipTurns = 0.25;

  /// Bounds and snap step of the spin and flip turn sliders, in whole
  /// degrees: from a quarter turn to three full turns.
  static const minTurnDegrees = 90;
  static const maxTurnDegrees = 1080;
  static const turnStepDegrees = 90;

  /// How far a looping pulse shrinks a layer when first picked: to 80 %
  /// rather than to nothing.
  static const loopPulseScaleFrom = 0.8;

  /// How large a zoom has a layer when first picked, where it is fully faded:
  /// three times its size.
  static const defaultZoomFrom = 3.0;

  /// Bounds and snap step of the zoom size slider, in percent of the layer's
  /// size. It starts above 100 %, as anything smaller is a scale.
  static const minZoomPercent = 110;
  static const maxZoomPercent = 500;
  static const zoomStepPercent = 10;

  /// Bounds of the wiggle tilt slider, in whole degrees.
  static const minWiggleDegrees = 2;
  static const maxWiggleDegrees = 30;

  /// Bounds and snap step of the bounce height slider, in percent of the
  /// layer's height.
  static const minBouncePercent = 10;
  static const maxBouncePercent = 200;
  static const bounceStepPercent = 10;

  /// The shortest loop the helper suggests: below this a cut stops reading
  /// as a loop and starts reading as a stutter.
  static const Duration loopPointMinLoop = Duration(seconds: 1);

  /// How long the quick look at the loop's first and last pictures may take.
  /// Past that Align loop is offered, and its repair finds out.
  static const Duration loopOutlookTimeout = Duration(seconds: 5);

  /// How much of the video the loop preview plays on each side of the seam.
  static const Duration loopSeamPreviewSide = Duration(milliseconds: 1200);

  /// The most frames per second tracking reads. A 60 fps clip is followed
  /// at 30, which halves the work and still keeps a keyframe per frame
  /// before the path is simplified.
  static const trackingMaxFrameRate = 30.0;

  /// How far, in canvas pixels, a layer following a tracked object may stray
  /// from the tracked path where the path is cut down to fewer keyframes.
  /// One pixel, under three in a 1080 px export: the cut is invisible, while
  /// a tighter one keeps a keyframe for nearly every frame of real footage,
  /// whose path is never quite straight, and crowds the layer's timeline bar.
  static const trackingKeyframeTolerance = 1.0;

  /// What a change of scale or opacity counts as in canvas pixels when the
  /// tracked path is cut down: the size of a typical layer, so a 1 % size
  /// change weighs as much as moving that layer's edge by 1 % of it.
  static const trackingKeyframeReferenceSize = 80.0;

  /// The side of the region a track starts with, as a share of the shorter
  /// side of the visible frame.
  static const trackingDefaultRegionShare = 0.28;

  /// The smallest side a tracked region can be dragged down to, as a share
  /// of the shorter side of the visible frame. Smaller holds too little
  /// detail to follow.
  static const trackingMinRegionShare = 0.08;

  /// How long a single export may run before it is treated as never returning.
  ///
  /// A liveness bound, not a performance budget: a real export of the
  /// [maxDuration] ceiling finishes in seconds, so this only has to sit above
  /// "slow" and below "forever" (#8488).
  static const Duration renderWatchdogTimeout = Duration(minutes: 5);

  /// How long the export of a video of up to [maxOutputDuration] may run:
  /// [renderWatchdogTimeout] for up to [seriesMaxDuration], and as much again
  /// for every further minute a published series is long.
  static Duration renderWatchdogTimeoutFor(Duration maxOutputDuration) =>
      renderWatchdogTimeout *
      math.max(
        1,
        (maxOutputDuration.inMilliseconds / seriesMaxDuration.inMilliseconds)
            .ceil(),
      );

  /// How long a render waits for an earlier render under its task id to let
  /// go of the id before it starts anyway.
  ///
  /// The plugin answers a cancelled render as soon as the cancel lands, so the
  /// hand-over normally takes one round trip. This bounds the cases where it
  /// does not: a cancel that never comes back, or a render stuck before it
  /// reached the platform. Without it one stuck render would hold up every
  /// later render of its draft. It matches the plugin's own 20 s no-progress
  /// watchdog. Past it, a platform still holding the id refuses the new
  /// render at once with `TASK_ALREADY_RUNNING`.
  static const Duration renderTaskHandoverTimeout = Duration(seconds: 20);

  /// How long a preview render — a transition seam or a speed body — may run
  /// before it is treated as never returning (#9347).
  ///
  /// Also a liveness bound, and one that has to clear a whole fan-out rather
  /// than one render. A seam's ≤ 6.3 s bounds only its output: first,
  /// `pro_video_editor` re-encodes each HEVC source that is 10-bit or HDR.
  /// On iOS and macOS that is only the windows its clips play when together
  /// they cover under 90% of the file, otherwise the whole *file*; on Android
  /// it is always the whole file. So on Android a seam between two
  /// minute-long 4K HDR clips pays two whole transcodes (the plugin measured
  /// a 4K re-encode at ~19 s alone).
  /// The preview asks for every seam and every retimed clip at once on each
  /// timeline change, all queued one at a time through the plugin's single
  /// encoder slot, so the last render of a six-clip HDR timeline on a
  /// throttled phone can legitimately wait well over a minute — and
  /// cancelling it there would only re-queue the same work. A render that
  /// genuinely stalls is ended by the plugin's own 20 s no-progress watchdog
  /// long before this fires; this is the outer net for one that never comes
  /// back at all. A stalled preview render costs an overlay and a retry
  /// rather than the user's export, so this sits below
  /// [renderWatchdogTimeout] but not by an order of magnitude.
  static const Duration previewRenderWatchdogTimeout = Duration(minutes: 2);

  /// How long the trim of a clip recorded past the remaining duration may run
  /// before it is treated as never returning (#8797).
  ///
  /// The trim is the only thing that settles the clip's processing signal, and
  /// proof generation, the speed render and the export all wait on that signal
  /// first. It re-encodes one clip no longer than [maxDuration], so like the
  /// others this is a liveness bound, not a budget. It sits below
  /// [renderWatchdogTimeout] so a stalled trim fails as a trim rather than
  /// spending the export's whole bound and reporting as an export timeout.
  static const Duration clipTrimWatchdogTimeout = Duration(minutes: 2);

  /// Frame grid the editor presents to the user.
  ///
  /// The timeline ruler labels sub-second positions in frames at this rate, so
  /// any control that has to line up against it — the audio in-point scrubber
  /// included — must resolve at least this finely, or it promises a precision
  /// it cannot deliver.
  static const int editorFps = 30;

  /// Minimum duration a rendered stop-motion video must reach.
  ///
  /// Very short clips (a single still ≈ 33ms) make looping players stutter and
  /// oscillate. The renderer repeats the captured sequence an integer number of
  /// times until the output is at least this long, preserving the per-frame
  /// timing and keeping the loop seamless.
  static const stopMotionMinOutputDuration = Duration(seconds: 1);

  /// Compositions shorter than this are too short a loop for the native
  /// player's position reports to describe.
  ///
  /// The player reports its position about five times a second, and the
  /// canvas's playhead clock, reaching the loop end between reports, parks
  /// there until the next one arrives. On a loop of a few frames that park is
  /// most of the loop, so below this length the clock wraps at the loop end
  /// instead. The timeline also jumps rather than glides to a position it is
  /// given while paused. See `isShortLoop`.
  ///
  /// Half a second gives a loop at least two reports per pass.
  static const shortLoopThreshold = Duration(milliseconds: 500);

  /// Default time offset for extracting video thumbnails.
  static const defaultThumbnailExtractTime = Duration(milliseconds: 200);

  /// Maximum time to wait for the text-overlay Google Fonts to load when
  /// restoring a draft. Already-cached fonts resolve instantly, so this only
  /// guards the first, uncached load before the canvas imports the overlays.
  static const textFontLoadTimeout = Duration(seconds: 3);

  /// How long a chroma-key screen measurement may run before it is treated
  /// as never returning.
  ///
  /// A liveness bound, not a performance budget: the measurement is a metadata
  /// call and three small thumbnail decodes, which finish in well under a
  /// second. The green-screen panel keeps Done disabled while it runs —
  /// confirming earlier would bake the preset the measurement is about to
  /// replace — so without this a decode that never calls back would lock the
  /// panel for good (#8904).
  static const Duration chromaKeyDetectTimeout = Duration(seconds: 15);

  /// Maximum time to wait for a draft write to complete before treating it as
  /// failed. A draft save is a local DB write that normally finishes in
  /// milliseconds; bounding it ensures a stalled write surfaces as a failure
  /// the UI can recover from, instead of leaving the save button wedged for
  /// the rest of the session.
  static const draftSaveTimeout = Duration(seconds: 15);

  /// Maximum time to wait for the screen pushed over the editor (the metadata /
  /// export screen) to finish its entrance transition before releasing the
  /// preview decoder anyway. Bounds the wait so a missing transition signal can
  /// never stall the export — the decoder is released (and the render proceeds)
  /// at the latest after this.
  static const coverTransitionTimeout = Duration(milliseconds: 1500);

  /// Longest the picture of the video stays over the canvas for a preview
  /// player rebuilt after the metadata screen to draw its first frame.
  static const previewFirstFrameTimeout = Duration(milliseconds: 1500);

  /// Maximum time the export waits for the preview and detached-clip players
  /// to release their decoders. A release normally takes well under a second;
  /// a native call that never returns must not keep the export from starting.
  static const decoderReleaseTimeout = Duration(seconds: 10);

  /// Primary accent color used in the video editor UI.
  static const primaryColor = Color(0xFFFFF140);

  /// Available colors for text overlays.
  static const colors = [
    Color(0xFFF9F7F6),
    Color(0xFF000000),
    Color(0xFF27C58B),
    Color(0xFFD0FBCB),
    Color(0xFFFFF140),
    Color(0xFFD2FF40),
    Color(0xFFFF7FAF),
    Color(0xFFFF7640),
    Color(0xFFA3A9FF),
    Color(0xFF8568FF),
    Color(0xFF34BBF1),
  ];

  /// The fewest colors a text gradient runs through (#10398).
  static const int minTextGradientColors = 2;

  /// The most colors a text gradient runs through: as many as the rainbow
  /// preset (`TextGradientPreset.rainbow`) has.
  static const int maxTextGradientColors = 6;

  /// The color a new audio visualizer draws in; it can pick any of [colors].
  static const Color audioVisualizerDefaultColor = VineTheme.vineGreen;

  /// The color the draw editor starts in; it can pick any of [colors].
  static const Color drawDefaultColor = VineTheme.vineGreen;

  /// How many frequency bands, or moments of a [AudioVisualizerLook.voice],
  /// an audio visualizer of [style] shows: enough for the shape to read as the
  /// sound, few enough that the bars stay wide on a phone.
  static int audioVisualizerBandCount(AudioVisualizerLook style) =>
      switch (style) {
        AudioVisualizerLook.bars => 24,
        AudioVisualizerLook.mirroredBars => 32,
        AudioVisualizerLook.wave => 16,
        AudioVisualizerLook.circle => 24,
        AudioVisualizerLook.voice => 32,
        AudioVisualizerLook.blocks => 16,
        AudioVisualizerLook.blob => 12,
      };

  /// The fewest bands the band slider of an audio visualizer picks; the most
  /// is every band the sound is measured in.
  static const int audioVisualizerMinBandCount = 6;

  /// How much of its share a bar of an audio visualizer of [style] fills
  /// unless the creator picks another width: the `LayerAudioVisualizer`
  /// defaults of pro_video_editor, and thinner for a
  /// [AudioVisualizerLook.voice], which tells it from the mirrored bars.
  static double audioVisualizerDefaultBarFill(AudioVisualizerLook style) =>
      switch (style) {
        AudioVisualizerLook.circle => 0.6,
        AudioVisualizerLook.voice => 0.5,
        _ => 0.7,
      };

  /// The thinnest and the widest bar the bar width slider picks.
  static const double audioVisualizerMinBarFill = 0.3;
  static const double audioVisualizerMaxBarFill = 0.95;

  /// How lively a new audio visualizer reacts: halfway between calm and
  /// lively.
  static const double audioVisualizerDefaultReaction = 0.5;

  /// The width of an audio visualizer of [style] against its height.
  static double audioVisualizerAspectRatio(AudioVisualizerLook style) =>
      style.isRound ? 1 : 3;

  /// How much of the canvas's width a new audio visualizer of [style] covers.
  static double audioVisualizerWidthFactor(AudioVisualizerLook style) =>
      style.isRound ? 0.5 : 0.8;

  /// How far below the middle of the canvas a new row of bars or wave sits,
  /// against the canvas's height: in its lower part, clear of a face.
  static const double audioVisualizerLowerOffset = 0.28;

  /// Available text fonts for text overlays, with the family name each one is
  /// published under.
  ///
  /// The first 35 are sorted by popularity; every later addition is appended.
  /// **Append only, never reorder or remove**: a caption track and a saved
  /// title style persist their font as an index into this list
  /// (`CaptionCustomStyle.fontIndex`, `TitleStyle.fontIndex`), so a moved
  /// entry silently changes the font of every saved draft and style. The font
  /// pickers do not show this order: they group the fonts by `category`, see
  /// `editorFontSections`.
  ///
  /// `familyName` is the name google_fonts publishes the family under, spaces
  /// and capitalisation included ('Press Start 2P', not 'PressStart2p'); it is
  /// also the label the font picker shows. `editorTextFontIndexFor` derives the
  /// serialized `fontFamily` identifier from it with the spaces stripped, so
  /// tests in `test/utils/editor_text_fonts_test.dart` pin both its serialized
  /// identifier and its exact published spelling, capitalisation and spacing.
  ///
  /// Every entry ships under the SIL Open Font License 1.1, Apache 2.0 or the
  /// Ubuntu Font License, all of which permit commercial use and leave text
  /// burned into an exported video unrestricted. Before adding a font, confirm
  /// it lives under `ofl/`, `apache/` or `ufl/` in
  /// https://github.com/google/fonts — nothing else is acceptable here — and
  /// add its copyright notice under that license to
  /// `assets/licenses/editor_fonts.json`, which credits it on the in-app
  /// license page. For OFL fonts the notice is the header of the family's
  /// `OFL.txt`; for the others it is the `copyright` field of its
  /// `METADATA.pb`.
  ///
  /// google_fonts downloads the whole font file on first use, so keep an
  /// addition's regular face well under a megabyte: that rules out the CJK
  /// families, which weigh several.
  static const List<EditorTextFont> textFontCatalogue = [
    (font: GoogleFonts.inter, familyName: 'Inter', category: .sans),
    (
      font: GoogleFonts.bricolageGrotesque,
      familyName: 'Bricolage Grotesque',
      category: .sans,
    ),
    (font: GoogleFonts.roboto, familyName: 'Roboto', category: .sans),
    (font: GoogleFonts.openSans, familyName: 'Open Sans', category: .sans),
    (font: GoogleFonts.notoSans, familyName: 'Noto Sans', category: .sans),
    (font: GoogleFonts.montserrat, familyName: 'Montserrat', category: .sans),
    (font: GoogleFonts.lato, familyName: 'Lato', category: .sans),
    (font: GoogleFonts.poppins, familyName: 'Poppins', category: .sans),
    (font: GoogleFonts.robotoMono, familyName: 'Roboto Mono', category: .mono),
    (font: GoogleFonts.oswald, familyName: 'Oswald', category: .sans),
    (font: GoogleFonts.raleway, familyName: 'Raleway', category: .sans),
    (font: GoogleFonts.ubuntu, familyName: 'Ubuntu', category: .sans),
    (font: GoogleFonts.nunito, familyName: 'Nunito', category: .sans),
    (font: GoogleFonts.rubik, familyName: 'Rubik', category: .sans),
    (
      font: GoogleFonts.merriweather,
      familyName: 'Merriweather',
      category: .serif,
    ),
    (
      font: GoogleFonts.playfairDisplay,
      familyName: 'Playfair Display',
      category: .serif,
    ),
    (font: GoogleFonts.nunitoSans, familyName: 'Nunito Sans', category: .sans),
    (font: GoogleFonts.lora, familyName: 'Lora', category: .serif),
    (font: GoogleFonts.ptSans, familyName: 'PT Sans', category: .sans),
    (font: GoogleFonts.workSans, familyName: 'Work Sans', category: .sans),
    (font: GoogleFonts.barlow, familyName: 'Barlow', category: .sans),
    (font: GoogleFonts.quicksand, familyName: 'Quicksand', category: .sans),
    (font: GoogleFonts.mulish, familyName: 'Mulish', category: .sans),
    (
      font: GoogleFonts.titilliumWeb,
      familyName: 'Titillium Web',
      category: .sans,
    ),
    (
      font: GoogleFonts.josefinSans,
      familyName: 'Josefin Sans',
      category: .sans,
    ),
    (
      font: GoogleFonts.bebasNeue,
      familyName: 'Bebas Neue',
      category: .headline,
    ),
    (font: GoogleFonts.comfortaa, familyName: 'Comfortaa', category: .sans),
    (font: GoogleFonts.lobster, familyName: 'Lobster', category: .script),
    (font: GoogleFonts.pacifico, familyName: 'Pacifico', category: .script),
    (
      font: GoogleFonts.dancingScript,
      familyName: 'Dancing Script',
      category: .script,
    ),
    (font: GoogleFonts.caveat, familyName: 'Caveat', category: .script),
    (
      font: GoogleFonts.permanentMarker,
      familyName: 'Permanent Marker',
      category: .script,
    ),
    (
      font: GoogleFonts.crimsonText,
      familyName: 'Crimson Text',
      category: .serif,
    ),
    (
      font: GoogleFonts.ibmPlexMono,
      familyName: 'IBM Plex Mono',
      category: .mono,
    ),
    (
      font: GoogleFonts.anonymousPro,
      familyName: 'Anonymous Pro',
      category: .mono,
    ),
    (font: GoogleFonts.anton, familyName: 'Anton', category: .headline),
    (font: GoogleFonts.bangers, familyName: 'Bangers', category: .headline),
    (
      font: GoogleFonts.archivoBlack,
      familyName: 'Archivo Black',
      category: .headline,
    ),
    (
      font: GoogleFonts.alfaSlabOne,
      familyName: 'Alfa Slab One',
      category: .headline,
    ),
    (
      font: GoogleFonts.luckiestGuy,
      familyName: 'Luckiest Guy',
      category: .headline,
    ),
    (
      font: GoogleFonts.lilitaOne,
      familyName: 'Lilita One',
      category: .headline,
    ),
    (font: GoogleFonts.righteous, familyName: 'Righteous', category: .headline),
    (font: GoogleFonts.russoOne, familyName: 'Russo One', category: .headline),
    (
      font: GoogleFonts.blackOpsOne,
      familyName: 'Black Ops One',
      category: .headline,
    ),
    (font: GoogleFonts.bungee, familyName: 'Bungee', category: .headline),
    (font: GoogleFonts.fredoka, familyName: 'Fredoka', category: .headline),
    (
      font: GoogleFonts.abrilFatface,
      familyName: 'Abril Fatface',
      category: .headline,
    ),
    (font: GoogleFonts.satisfy, familyName: 'Satisfy', category: .script),
    (
      font: GoogleFonts.greatVibes,
      familyName: 'Great Vibes',
      category: .script,
    ),
    (font: GoogleFonts.sacramento, familyName: 'Sacramento', category: .script),
    (font: GoogleFonts.amaticSc, familyName: 'Amatic SC', category: .script),
    (
      font: GoogleFonts.shadowsIntoLight,
      familyName: 'Shadows Into Light',
      category: .script,
    ),
    (
      font: GoogleFonts.indieFlower,
      familyName: 'Indie Flower',
      category: .script,
    ),
    (
      font: GoogleFonts.patrickHand,
      familyName: 'Patrick Hand',
      category: .script,
    ),
    (font: GoogleFonts.kalam, familyName: 'Kalam', category: .script),
    (font: GoogleFonts.courgette, familyName: 'Courgette', category: .script),
    (font: GoogleFonts.rockSalt, familyName: 'Rock Salt', category: .script),
    (
      font: GoogleFonts.cormorantGaramond,
      familyName: 'Cormorant Garamond',
      category: .serif,
    ),
    (font: GoogleFonts.ebGaramond, familyName: 'EB Garamond', category: .serif),
    (
      font: GoogleFonts.libreBaskerville,
      familyName: 'Libre Baskerville',
      category: .serif,
    ),
    (
      font: GoogleFonts.dmSerifDisplay,
      familyName: 'DM Serif Display',
      category: .serif,
    ),
    (font: GoogleFonts.cinzel, familyName: 'Cinzel', category: .serif),
    (font: GoogleFonts.robotoSlab, familyName: 'Roboto Slab', category: .serif),
    (font: GoogleFonts.dmSans, familyName: 'DM Sans', category: .sans),
    (font: GoogleFonts.manrope, familyName: 'Manrope', category: .sans),
    (
      font: GoogleFonts.plusJakartaSans,
      familyName: 'Plus Jakarta Sans',
      category: .sans,
    ),
    (font: GoogleFonts.figtree, familyName: 'Figtree', category: .sans),
    (
      font: GoogleFonts.spaceGrotesk,
      familyName: 'Space Grotesk',
      category: .sans,
    ),
    (font: GoogleFonts.outfit, familyName: 'Outfit', category: .sans),
    (font: GoogleFonts.spaceMono, familyName: 'Space Mono', category: .mono),
    (
      font: GoogleFonts.courierPrime,
      familyName: 'Courier Prime',
      category: .mono,
    ),
    (
      font: GoogleFonts.specialElite,
      familyName: 'Special Elite',
      category: .mono,
    ),
    (font: GoogleFonts.vt323, familyName: 'VT323', category: .mono),
    (
      font: GoogleFonts.pressStart2p,
      familyName: 'Press Start 2P',
      category: .mono,
    ),
    (font: GoogleFonts.orbitron, familyName: 'Orbitron', category: .mono),
    (font: GoogleFonts.creepster, familyName: 'Creepster', category: .themed),
    (font: GoogleFonts.monoton, familyName: 'Monoton', category: .effect),
    (font: GoogleFonts.pirataOne, familyName: 'Pirata One', category: .themed),
    (
      font: GoogleFonts.unifrakturMaguntia,
      familyName: 'UnifrakturMaguntia',
      category: .themed,
    ),
    (font: GoogleFonts.titanOne, familyName: 'Titan One', category: .headline),
    (
      font: GoogleFonts.paytoneOne,
      familyName: 'Paytone One',
      category: .headline,
    ),
    (
      font: GoogleFonts.passionOne,
      familyName: 'Passion One',
      category: .headline,
    ),
    (
      font: GoogleFonts.staatliches,
      familyName: 'Staatliches',
      category: .headline,
    ),
    (font: GoogleFonts.teko, familyName: 'Teko', category: .headline),
    (
      font: GoogleFonts.rubikMonoOne,
      familyName: 'Rubik Mono One',
      category: .headline,
    ),
    (font: GoogleFonts.unbounded, familyName: 'Unbounded', category: .headline),
    (font: GoogleFonts.chewy, familyName: 'Chewy', category: .headline),
    (font: GoogleFonts.shrikhand, familyName: 'Shrikhand', category: .headline),
    (font: GoogleFonts.knewave, familyName: 'Knewave', category: .headline),
    (
      font: GoogleFonts.bungeeShade,
      familyName: 'Bungee Shade',
      category: .effect,
    ),
    (
      font: GoogleFonts.bungeeInline,
      familyName: 'Bungee Inline',
      category: .effect,
    ),
    (
      font: GoogleFonts.bungeeOutline,
      familyName: 'Bungee Outline',
      category: .effect,
    ),
    (
      font: GoogleFonts.rubikGlitch,
      familyName: 'Rubik Glitch',
      category: .effect,
    ),
    (
      font: GoogleFonts.rubikWetPaint,
      familyName: 'Rubik Wet Paint',
      category: .effect,
    ),
    (
      font: GoogleFonts.kaushanScript,
      familyName: 'Kaushan Script',
      category: .script,
    ),
    (font: GoogleFonts.yellowtail, familyName: 'Yellowtail', category: .script),
    (font: GoogleFonts.allura, familyName: 'Allura', category: .script),
    (font: GoogleFonts.parisienne, familyName: 'Parisienne', category: .script),
    (font: GoogleFonts.cookie, familyName: 'Cookie', category: .script),
    (
      font: GoogleFonts.homemadeApple,
      familyName: 'Homemade Apple',
      category: .script,
    ),
    (font: GoogleFonts.gochiHand, familyName: 'Gochi Hand', category: .script),
    (
      font: GoogleFonts.architectsDaughter,
      familyName: 'Architects Daughter',
      category: .script,
    ),
    (
      font: GoogleFonts.gloriaHallelujah,
      familyName: 'Gloria Hallelujah',
      category: .script,
    ),
    (
      font: GoogleFonts.sedgwickAve,
      familyName: 'Sedgwick Ave',
      category: .script,
    ),
    (font: GoogleFonts.bodoniModa, familyName: 'Bodoni Moda', category: .serif),
    (font: GoogleFonts.fraunces, familyName: 'Fraunces', category: .serif),
    (
      font: GoogleFonts.instrumentSerif,
      familyName: 'Instrument Serif',
      category: .serif,
    ),
    (font: GoogleFonts.yesevaOne, familyName: 'Yeseva One', category: .serif),
    (font: GoogleFonts.prata, familyName: 'Prata', category: .serif),
    (
      font: GoogleFonts.instrumentSans,
      familyName: 'Instrument Sans',
      category: .sans,
    ),
    (font: GoogleFonts.sora, familyName: 'Sora', category: .sans),
    (font: GoogleFonts.lexend, familyName: 'Lexend', category: .sans),
    (font: GoogleFonts.kanit, familyName: 'Kanit', category: .sans),
    (font: GoogleFonts.exo2, familyName: 'Exo 2', category: .sans),
    (font: GoogleFonts.urbanist, familyName: 'Urbanist', category: .sans),
    (
      font: GoogleFonts.jetBrainsMono,
      familyName: 'JetBrains Mono',
      category: .mono,
    ),
    (font: GoogleFonts.silkscreen, familyName: 'Silkscreen', category: .mono),
    (
      font: GoogleFonts.pixelifySans,
      familyName: 'Pixelify Sans',
      category: .mono,
    ),
    (font: GoogleFonts.audiowide, familyName: 'Audiowide', category: .mono),
    (font: GoogleFonts.michroma, familyName: 'Michroma', category: .mono),
    (font: GoogleFonts.nosifer, familyName: 'Nosifer', category: .themed),
    (
      font: GoogleFonts.mountainsOfChristmas,
      familyName: 'Mountains of Christmas',
      category: .themed,
    ),
    (
      font: GoogleFonts.metalMania,
      familyName: 'Metal Mania',
      category: .themed,
    ),
    (font: GoogleFonts.cairo, familyName: 'Cairo', category: .otherScripts),
    (font: GoogleFonts.lalezar, familyName: 'Lalezar', category: .otherScripts),
    (
      font: GoogleFonts.reemKufi,
      familyName: 'Reem Kufi',
      category: .otherScripts,
    ),
    (
      font: GoogleFonts.blackHanSans,
      familyName: 'Black Han Sans',
      category: .otherScripts,
    ),
    (
      font: GoogleFonts.doHyeon,
      familyName: 'Do Hyeon',
      category: .otherScripts,
    ),
  ];

  /// The fonts of [textFontCatalogue], in catalogue order.
  ///
  /// Indices line up with [textFontCatalogue], which is what
  /// `CaptionCustomStyle.fontIndex` persists, so the list is unmodifiable: a
  /// runtime insert or removal would silently repoint saved drafts.
  static final List<TextFont> textFonts = List.unmodifiable([
    for (final entry in textFontCatalogue) entry.font,
  ]);

  /// Width of drawing tool items in the draw editor toolbar.
  static const double drawItemWidth = 48.0;

  /// Thinnest stroke the draw editor's brush size slider reaches, in logical
  /// pixels of the editor body.
  static const double drawMinStrokeWidth = 2.0;

  /// Thickest stroke the draw editor's brush size slider reaches; see
  /// [drawMinStrokeWidth].
  static const double drawMaxStrokeWidth = 40.0;

  /// How long the brush preview takes to fade out after the brush size
  /// slider is released.
  static const Duration drawBrushPreviewFadeDuration = Duration(
    milliseconds: 250,
  );

  /// How many frames before the current one can show faintly while an
  /// animation is drawn frame by frame; 0 shows none.
  static const List<int> drawOnionSkinFrameOptions = [0, 1, 2, 3];

  /// How many frames before the current one show faintly until the creator
  /// picks another number.
  static const int drawDefaultOnionSkinFrames = 1;

  /// Standard deviation of the blur that hides an area, in logical pixels of
  /// the editor canvas. The preview blurs with it, and the export scales it
  /// to the video's pixels like the area itself.
  static const double censorBlurSigma = 14.0;

  /// Edge length of a pixelate block that hides an area, in logical pixels
  /// of the editor canvas; see [censorBlurSigma].
  static const double censorPixelBlockSize = 12.0;

  /// Intensity the censor tools start at, on the 0 to 1 slider they share: the
  /// strength of [censorBlurSigma] and [censorPixelBlockSize].
  static const double censorDefaultIntensity = 0.5;

  /// How many times stronger the strongest censor intensity is than the
  /// default, and weaker the weakest.
  static const double censorIntensityRange = 4.0;

  /// How long the hint of the censor tool takes to fade out once an area is
  /// hidden, and back in once there is none.
  static const Duration censorHintFadeDuration = Duration(milliseconds: 200);

  /// Border radius applied to the video editor canvas.
  static const double canvasRadius = 8.0;

  /// Base font size in pixels for text overlays.
  static const double baseFontSize = 24.0;

  /// Minimum font scale multiplier for text overlays.
  static const double minFontScale = 0.5;

  /// Maximum font scale multiplier for text overlays.
  static const double maxFontScale = 4.0;

  /// Minimum playback speed multiplier for clips.
  static const double clipSpeedMin = 0.25;

  /// Maximum playback speed multiplier for clips.
  static const double clipSpeedMax = 3.0;

  /// Maximum volume multiplier for clips and audio tracks (300 %).
  static const double volumeMax = 3.0;

  /// Step size between discrete speed values on the clip speed slider.
  static const double clipSpeedStep = 0.05;

  /// One-tap speeds offered next to the clip speed slider.
  ///
  /// Each value must lie within [clipSpeedMin]..[clipSpeedMax] and on the
  /// [clipSpeedStep] grid, so the slider can land on it exactly.
  static const List<double> clipSpeedPresets = [0.25, 0.5, 1, 1.5, 2, 3];

  /// How many points a clip's speed curve has, spread evenly over the clip;
  /// each can be dragged between [clipSpeedMin] and [clipSpeedMax].
  static const int clipSpeedRampPointCount = 5;

  /// Step size between discrete values on the fade slider of a sound or an
  /// effect.
  static const Duration fadeStep = Duration(milliseconds: 100);

  /// Background color for the text editor overlay.
  static const Color textEditorBackground = Color(0x9B000000);

  /// System overlay style for the full-screen media surfaces — recorder,
  /// editor, metadata preview and the camera permission gate.
  ///
  /// Both bars follow the palette. The camera preview and the editor canvas
  /// are inset behind a [SafeArea], so the status bar sits on the screen's own
  /// background rather than on content — light icons there would be invisible
  /// once that background goes light. The Android system navigation bar sits
  /// under the screen's chrome for the same reason. The editor's start view is
  /// the exception on a short phone: its video lies under the status bar, whose
  /// icons it keeps light.
  static SystemUiOverlayStyle uiOverlayStyleFor(VineThemeColors colors) {
    final isLight = colors.isLight;
    return SystemUiOverlayStyle(
      statusBarColor: VineTheme.transparent,
      statusBarIconBrightness: isLight ? Brightness.dark : Brightness.light,
      statusBarBrightness: isLight ? Brightness.light : Brightness.dark,
      systemNavigationBarColor: colors.surfaceContainerHigh,
      systemNavigationBarIconBrightness: isLight
          ? Brightness.dark
          : Brightness.light,
    );
  }

  /// Height of the bottom action bar in the video editor.
  static const double bottomBarHeight = 90;

  /// Delay before background isolates start processing to avoid
  /// contention with the main isolate during editor initialisation.
  static const isolatesInitialisationDelay = Duration(milliseconds: 500);

  /// Video quality for recording and editing
  static const DivineVideoQuality quality = DivineVideoQuality.fhd;

  /// Fallback export quality used after the device rejects the primary
  /// [quality] with a `RenderEncoderException`.
  ///
  /// A 720p canvas needs far fewer encoder resources than 1080p, so a
  /// codec-limited device that cannot allocate an [quality] encoder can still
  /// finish the export at this reduced tier instead of losing the edit.
  static const DivineVideoQuality encoderFallbackQuality =
      DivineVideoQuality.hd;

  /// The loudest a published video may be, in LUFS integrated (ITU-R
  /// BS.1770): the level most streaming platforms play at.
  ///
  /// The final export turns a louder mix down to it and keeps a quieter one
  /// as it is (#10252). Evening out quiet videos is playback's job (#3789).
  static const double maxExportLoudness = -14;

  /// Settle delay between export encoder attempts after a
  /// `RenderEncoderException`.
  ///
  /// Encoder-init failures on codec-limited devices are usually transient
  /// contention: the preview decoder the editor just released (the #5522
  /// decoder-release gate) — or another app codec — has not been reclaimed by
  /// the OS media server yet. The plugin's own in-process fallback chain runs
  /// every attempt within a few hundred ms, so it cannot outlast that window;
  /// waiting before the Dart-level retry lets the codec free up.
  static const encoderRetrySettleDelay = Duration(milliseconds: 800);

  /// Hero animation tag for the back button in the video editor.
  static const heroBackButtonId = 'Video-Editor-Back-Button';

  /// Hero animation tag for the final clip-preview in the video editor.
  static const heroMetaPreviewId = 'Video-metadata-clip-preview-video';

  /// Corner radius of the clip-preview thumbnails that carry
  /// [heroMetaPreviewId]. The preview screen morphs its flight out of this
  /// shape into the stage's rounded bottom, so the thumbnails and the flight
  /// cannot drift apart. The cover screen is the other destination on that
  /// tag and keeps its own rounding.
  static const clipPreviewCornerRadius = 16.0;

  /// Hero animation tag for the audio-chip in the video editor.
  static const heroAudioChipId = 'Video-Editor-Audio-Chip';

  /// Hero animation tag for the toolbar leading (close) button.
  static const heroToolbarLeadingId = 'Video-Editor-Toolbar-Leading';

  /// Hero animation tag for the toolbar trailing (done) button.
  static const heroToolbarTrailingId = 'Video-Editor-Toolbar-Trailing';

  /// Placeholder for [TuneAdjustmentItem.icon].
  ///
  /// The tune editor's built-in chrome (app bar + bottom bar) is fully replaced
  /// by our custom text-chip bar, so the required `icon` field is never
  /// rendered. A single placeholder satisfies it without adding raw Material
  /// `Icons.*` — the DivineIcon ratchet forbids them here and DivineIcon
  /// exposes no `IconData`.
  static const IconData _unusedTuneIcon = IconData(0);

  /// The colour matrix of the adjustments no matrix can express, which
  /// leaves every pixel as it is: the native `divine.adjust` effect draws
  /// them instead (see `adjustVideoEffectKinds`).
  static List<double> _noColorMatrix(double _) => const [
    1, 0, 0, 0, 0, //
    0, 1, 0, 0, 0, //
    0, 0, 1, 0, 0, //
    0, 0, 0, 1, 0, //
  ];

  /// Tune adjustment options exposed by the tune sub-editor.
  ///
  /// Mirrors pro_image_editor's `tunePresets` (which is not part of the
  /// package's public API) so the same list can be passed to both the editor
  /// config and the custom bottom bar, guaranteeing the `TuneEditorState`'s
  /// `selectedIndex` maps to the same adjustment our UI shows. The `icon` is
  /// never rendered — the custom bar draws its own localized text chips (see
  /// [_unusedTuneIcon]) — but the English `label` names the adjustment on its
  /// timeline bar (`TimelineOverlayBloc`).
  ///
  /// The twelve sliders the bar shows as chips come first, then the Color
  /// section's hue, saturation and lightness of each colour band
  /// ([adjustColorKinds]) and the Curve section's points
  /// ([adjustCurveKinds]), which the bar groups behind one chip each.
  ///
  /// Highlights, shadows, vibrance, sharpen and every Color and Curve value
  /// carry no colour matrix ([_noColorMatrix]); the native `divine.adjust`
  /// effect draws them. A whole Color or Curve section names its timeline bar
  /// once, as `Color` or `Curve`.
  static final List<TuneAdjustmentItem> tuneAdjustments = [
    ..._sliderAdjustments,
    for (final band in AdjustColorBand.values)
      for (final property in AdjustColorProperty.values)
        TuneAdjustmentItem(
          id: band.kindOf(property),
          icon: _unusedTuneIcon,
          label: 'Color',
          min: -1,
          max: 1,
          toMatrix: _noColorMatrix,
        ),
    for (final channel in AdjustCurveChannel.values)
      for (final point in AdjustCurvePoint.values)
        TuneAdjustmentItem(
          id: channel.kindOf(point),
          icon: _unusedTuneIcon,
          label: 'Curve',
          min: point.min,
          max: point.max,
          toMatrix: _noColorMatrix,
        ),
  ];

  /// The adjustments with a slider of their own, one chip each.
  static const List<TuneAdjustmentItem> _sliderAdjustments = [
    TuneAdjustmentItem(
      id: 'brightness',
      icon: _unusedTuneIcon,
      label: 'Brightness',
      min: -0.5,
      max: 0.5,
      labelMultiplier: 200,
      toMatrix: ColorFilterAddons.brightness,
    ),
    TuneAdjustmentItem(
      id: 'contrast',
      icon: _unusedTuneIcon,
      label: 'Contrast',
      min: -0.5,
      max: 0.5,
      labelMultiplier: 200,
      toMatrix: ColorFilterAddons.contrast,
    ),
    TuneAdjustmentItem(
      id: 'highlights',
      icon: _unusedTuneIcon,
      label: 'Highlights',
      min: -1,
      max: 1,
      toMatrix: _noColorMatrix,
    ),
    TuneAdjustmentItem(
      id: 'shadows',
      icon: _unusedTuneIcon,
      label: 'Shadows',
      min: -1,
      max: 1,
      toMatrix: _noColorMatrix,
    ),
    TuneAdjustmentItem(
      id: 'saturation',
      icon: _unusedTuneIcon,
      label: 'Saturation',
      min: -0.5,
      max: 0.5,
      labelMultiplier: 200,
      toMatrix: ColorFilterAddons.saturation,
    ),
    TuneAdjustmentItem(
      id: 'vibrance',
      icon: _unusedTuneIcon,
      label: 'Vibrance',
      min: -1,
      max: 1,
      toMatrix: _noColorMatrix,
    ),
    TuneAdjustmentItem(
      id: 'exposure',
      icon: _unusedTuneIcon,
      label: 'Exposure',
      min: -1,
      max: 1,
      toMatrix: ColorFilterAddons.exposure,
    ),
    TuneAdjustmentItem(
      id: 'hue',
      icon: _unusedTuneIcon,
      label: 'Hue',
      min: -0.25,
      max: 0.25,
      divisions: 400,
      labelMultiplier: 400,
      toMatrix: ColorFilterAddons.hue,
    ),
    TuneAdjustmentItem(
      id: 'temperature',
      icon: _unusedTuneIcon,
      label: 'Temperature',
      min: -0.5,
      max: 0.5,
      labelMultiplier: 200,
      toMatrix: ColorFilterAddons.temperature,
    ),
    TuneAdjustmentItem(
      id: 'tint',
      icon: _unusedTuneIcon,
      label: 'Tint',
      min: -0.5,
      max: 0.5,
      labelMultiplier: 200,
      toMatrix: ColorFilterAddons.tint,
    ),
    TuneAdjustmentItem(
      id: 'fade',
      icon: _unusedTuneIcon,
      label: 'Fade',
      min: -1,
      max: 1,
      toMatrix: ColorFilterAddons.fade,
    ),
    TuneAdjustmentItem(
      id: 'sharpen',
      icon: _unusedTuneIcon,
      label: 'Sharpen',
      min: 0,
      max: 1,
      divisions: 100,
      toMatrix: _noColorMatrix,
    ),
  ];
}
