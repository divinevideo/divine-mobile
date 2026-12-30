// ABOUTME: Why a video render produced no output
// ABOUTME: Shared by the render service, editor state and the failure overlay

/// Why a render produced no output.
enum VideoRenderFailureReason {
  emptyClips('empty_clips'),
  stopMotionAssembly('stop_motion_assembly'),
  nativeRender('native_render'),

  /// The device has no room left for the export (#7125).
  ///
  /// Split from [nativeRender] because the recovery differs: a retry walks
  /// into the same wall, so the UI asks the user to free up space instead.
  insufficientStorage('insufficient_storage'),
  canceled('canceled'),

  /// The export ran past the render watchdog without settling — a native
  /// call stopped responding (#8488).
  timedOut('timed_out'),

  /// A sound on the timeline could not be fetched for muxing: every download
  /// attempt failed.
  ///
  /// The export stops here rather than shipping the video without the sound
  /// the user picked. The editor preview plays the same sound straight from
  /// the network, so a silent export used to be the only sign the download
  /// had failed — and it came after the post was already public.
  audioUnavailable('audio_unavailable'),

  /// An animated sticker could not be fetched for the export.
  ///
  /// As with [audioUnavailable], the export stops rather than shipping the
  /// sticker standing still when the editor showed it moving.
  stickerUnavailable('sticker_unavailable'),

  /// The color table of a look that is not in the app could not be fetched.
  ///
  /// As with [stickerUnavailable], the export stops rather than shipping the
  /// video without the look the user picked.
  lookUnavailable('look_unavailable'),

  /// The device ran out of decoders compositing the detached clips (#10141).
  ///
  /// The export decodes all detached clips at once, one decoder each, on top
  /// of the timeline track. Past what the device can open, a retry fails the
  /// same way, so the UI asks the user to put some clips back on the timeline
  /// instead.
  tooManyDetachedClips('too_many_detached_clips');

  const VideoRenderFailureReason(this.traceValue);

  /// Stable telemetry value, independent of enum names.
  final String traceValue;
}
