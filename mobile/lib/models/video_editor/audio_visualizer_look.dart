// ABOUTME: The looks a creator can pick for an audio visualizer, and how each
// ABOUTME: one is drawn and laid out.

import 'package:pro_video_editor/pro_video_editor.dart'
    show AudioVisualizerStyle;

/// How an audio visualizer shows the sound, in the order the sheet offers
/// them. Saved with a visualizer by name, so a name stays as it is.
enum AudioVisualizerLook {
  /// A bar per frequency band, growing up from the bottom.
  bars(AudioVisualizerStyle.bars),

  /// A bar per frequency band, growing up and down from the middle line.
  mirroredBars(AudioVisualizerStyle.mirroredBars),

  /// A filled wave through the frequency bands.
  wave(AudioVisualizerStyle.wave),

  /// A ring of bars, one per frequency band down each side.
  circle(AudioVisualizerStyle.circle),

  /// Bars that show how loud the whole sound is over time, as a voice message
  /// does: the playhead in the middle, what played before it on the left and
  /// what comes next on the right. See `audioTimelineLevels`.
  voice(AudioVisualizerStyle.mirroredBars),

  /// A stack of blocks per frequency band, like the lights of an equalizer.
  blocks(AudioVisualizerStyle.blocks),

  /// A filled round shape that swells with the sound.
  blob(AudioVisualizerStyle.blob);

  const AudioVisualizerLook(this.painted);

  /// The style its levels are drawn in, in the editor and the export.
  final AudioVisualizerStyle painted;

  /// Whether its bars stand for moments of the sound instead of frequency
  /// bands.
  bool get showsTimeline => this == voice;

  /// Whether it is as wide as it is high and sits in the middle of the video.
  bool get isRound => this == circle || this == blob;

  /// Whether it has bars whose width can be picked.
  bool get hasBars => this != wave && this != blob;
}
