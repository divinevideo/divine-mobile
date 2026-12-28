// ABOUTME: Names what a native video render is for, so a report about one that
// ABOUTME: never finished says which feature started it

/// What a native video render was started for.
///
/// `InterruptedRenderMonitor` writes the name into the marker of the render.
enum RenderPurpose {
  /// The finished video of a draft, to publish or keep.
  export,

  /// Several clips joined into one clip of the timeline.
  mergeClips,

  /// One clip saved to the library.
  saveClip,

  /// A recording cut to the time that is left.
  trimRecording,

  /// A clip cropped to another aspect ratio.
  cropClip,

  /// A clip cropped to the shape of the video before the clips are joined.
  normalizeClip,

  /// The preview of a transition between two clips.
  transitionPreview,

  /// The preview of a clip at another speed.
  speedPreview,

  /// A clip played backwards.
  reverse,

  /// A clip played forwards and backwards.
  boomerang,

  /// A clip cropped, rotated or flipped.
  transform,

  /// A clip steadied.
  stabilize,

  /// A clip whose end is matched to its start.
  alignLoop,

  /// A clip with its background keyed out.
  chromaKey,

  /// The last pass of a render with clips over the timeline, which draws them
  /// onto it, or one of those clips brought to its speed before that.
  detachedClips,

  /// Several clips shown side by side.
  splitScreen,

  /// The sound of a clip under a speed ramp.
  rampedAudio,

  /// The clips of a draft joined right before its upload.
  joinForUpload,

  /// One part of a series cut out of its render.
  cutSeriesPart,

  /// The parts of a series joined into one file.
  joinSeries,

  /// A downloaded video with the Divine watermark.
  watermark,

  /// The recap of a year.
  yearInReview,
}
