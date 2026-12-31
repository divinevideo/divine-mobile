// ABOUTME: The tools the video editor's Add sheet offers.

/// A tool that adds something to the video or changes it, in the order the
/// Add sheet shows them.
///
/// The names are stored, see `EditorViewRepository`, so renaming one
/// forgets it for whoever used it last.
enum VideoEditorTool {
  camera,
  library,
  layout,
  audio,
  voiceOver,
  text,
  filter,
  effects,
  tune,
  draw,
  censor,
  stickers,
  audioVisualizer,
  captions,

  /// Last, as it can do nothing for most videos.
  alignLoop,
}
