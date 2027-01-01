// ABOUTME: InheritedWidget providing access to the ProImageEditor instance.
// ABOUTME: Allows child widgets to call editor methods directly without callbacks.

import 'package:flutter/widgets.dart';
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/extensions/clip_keyframes.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/models/video_editor/clip_mask_window.dart';
import 'package:openvine/models/video_editor/live_equalizer.dart';
import 'package:openvine/models/video_editor/live_volume.dart';
import 'package:openvine/observability/editor_ready_trace.dart';
import 'package:openvine/widgets/video_editor/main_editor/editor_preview_decoders.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas_fit.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_clip_mask_preview.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

/// Provides access to the [ProImageEditorState] for descendant widgets.
///
/// This allows toolbar widgets to directly call editor methods (undo, redo,
/// openTextEditor, etc.) without needing callbacks through a BLoC.
///
/// Usage:
/// ```dart
/// VideoEditorScope.of(context).editor?.undoAction();
/// ```
class VideoEditorScope extends InheritedWidget {
  /// Creates a [VideoEditorScope].
  const VideoEditorScope({
    required this.editorKey,
    required this.removeAreaKey,
    required this.onAddStickers,
    required this.onOpenCamera,
    required this.onOpenClipsEditor,
    required this.onAddEditTextLayer,
    required this.onOpenMusicLibrary,
    required this.onOpenVoiceOver,
    required this.onOpenCaptions,
    required this.onOpenEffects,
    required this.originalClipAspectRatio,
    required this.bodySizeNotifier,
    required this.zoomMatrixNotifier,
    required this.playTimeNotifier,
    required this.playheadAdvancingNotifier,
    required this.fromLibrary,
    this.targetClipAspectRatio,
    this.canvasBodyKey,
    this.editorOverride,
    this.awaitPushCoverTransition,
    this.liveVolumeNotifier,
    this.cancelLiveVolumePreview,
    this.liveEqualizerNotifier,
    this.liveClipMaskNotifier,
    this.liveClipKeyframesNotifier,
    this.liveCaptionTrackNotifier,
    this.canvasToolPanelHeightNotifier,
    this.clipFrameTracker,
    this.previewReleasedNotifier,
    this.previewDecoders,
    this.layerCaptureNotifier,
    this.secondaryCameraPlacementNotifier,
    this.readyTrace,
    this.onAddAudioVisualizer,
    this.onReplaceSong,
    this.onOpenLayout,
    this.onFreshSessionReady,
    super.child = const SizedBox.shrink(),
    super.key,
  }) : assert(
         liveVolumeNotifier == null || cancelLiveVolumePreview != null,
         'A live volume notifier requires its owner cancellation callback.',
       );

  /// Global key to access the [ProImageEditorState].
  final GlobalKey<ProImageEditorState> editorKey;

  /// Direct editor reference, used in tests to inject a mock.
  ///
  /// When non-null this takes precedence over [editorKey.currentState].
  @visibleForTesting
  final ProImageEditorState? editorOverride;

  /// Global key to access the remove area widget.
  final GlobalKey removeAreaKey;

  /// Global key on the canvas body — the box the editor is laid out in.
  ///
  /// [canvasBodyRect] turns it into the body's rectangle on screen, which is
  /// what maps a touch anywhere over the editor back into layer coordinates.
  /// Optional so widgets can be tested without a canvas; a feature that needs
  /// the rectangle is expected to stay out of the way when it is absent.
  final GlobalKey? canvasBodyKey;

  /// Callback to open the sticker picker.
  final VoidCallback onAddStickers;

  /// Callback to open the audio visualizer sheet and add a visualizer, or
  /// `null` where the editor offers none.
  final VoidCallback? onAddAudioVisualizer;

  /// Callback to open the in-editor camera recorder.
  final VoidCallback onOpenCamera;

  /// Callback to open the split-screen layout screen, or `null` where the
  /// editor offers none.
  final VoidCallback? onOpenLayout;

  /// Called once the canvas is up in a session that starts without a saved
  /// history, such as one straight from the camera, where the editor places
  /// what a new video starts with; `null` where it places nothing.
  final VoidCallback? onFreshSessionReady;

  /// Callback to open the clips editor.
  final VoidCallback onOpenClipsEditor;

  /// Callback to open the music library and add the song picked there.
  final VoidCallback onOpenMusicLibrary;

  /// Callback to open the music library and put the song picked there in the
  /// place of the given one, or `null` where the editor offers no swap.
  final ValueChanged<AudioEvent>? onReplaceSong;

  /// Callback to open the voice-over recorder.
  final VoidCallback onOpenVoiceOver;

  /// Callback to open the captions editor.
  final VoidCallback onOpenCaptions;

  /// Callback to open the video effects editor.
  final VoidCallback onOpenEffects;

  /// Original aspect ratio of the clip being edited.
  final double originalClipAspectRatio;

  /// Target crop aspect ratio of the clip being edited.
  final double? targetClipAspectRatio;

  /// Whether the editor was opened from the Library screen (its clips or
  /// drafts tab).
  final bool fromLibrary;

  /// Notifier for the body size, updated by [_CanvasFitter].
  final ValueNotifier<Size> bodySizeNotifier;

  /// Notifier for the current editor zoom transform (identity = not zoomed),
  /// driven by the editor's zoom matrix. The letterbox scrim applies the same
  /// transform so the bars move/scale with the magnified frame instead of
  /// dimming it.
  final ValueNotifier<Matrix4> zoomMatrixNotifier;

  /// Notifier for the editor play time (timeline space), updated every
  /// playhead step — the same value that drives the burned-in layers — and by
  /// the timeline while the user scrubs. Canvas overlays (e.g. the CC caption
  /// pill) listen to this so they move with the layers and follow a scrub
  /// before its seek lands.
  final ValueNotifier<Duration> playTimeNotifier;

  /// Whether [playTimeNotifier] is currently being advanced by playback.
  ///
  /// The notifier only fires on change, so a pause is the *absence* of ticks —
  /// something a listener can only infer from a timeout, and a timeout is
  /// either slow to react or trips on ordinary UI-thread jank. This says it
  /// outright, from the canvas that owns both playback tickers. A scrub moves
  /// the playhead with this `false`: the frame under the finger has to follow,
  /// but nothing should be *playing*.
  final ValueNotifier<bool> playheadAdvancingNotifier;

  /// The volume being dragged in the timeline's volume panel, null while
  /// none is. The canvas plays it before it is committed on release.
  final ValueNotifier<LiveVolume?>? liveVolumeNotifier;

  /// Cancels the expected preview and restores its current committed gain.
  /// The notifier owner guards its lifetime and rejects stale requests.
  final bool Function(LiveVolume expected)? cancelLiveVolumePreview;

  /// The equalizer being changed in the equalizer sheet, null while none is.
  /// The canvas plays it before it is committed on confirm.
  final ValueNotifier<LiveEqualizer?>? liveEqualizerNotifier;

  /// The timeline clip mask being changed in the mask editor, null while
  /// none is. The preview draws it before it is committed on confirm.
  final ValueNotifier<LiveClipMask?>? liveClipMaskNotifier;

  /// The keyframes of the timeline clip whose motion is being changed, null
  /// while none is. The preview moves the clip by them before they are
  /// committed on confirm.
  final ValueNotifier<LiveClipKeyframes?>? liveClipKeyframesNotifier;

  /// The captions being changed in the captions editor, null while none are.
  /// The caption pill shows them before they are committed on confirm.
  final ValueNotifier<CaptionTrack?>? liveCaptionTrackNotifier;

  /// How tall the panel of the open canvas tool — the mask editor or a
  /// clip's motion editor — is, above the bottom safe area. It grows and
  /// shrinks with what the panel shows, and the editor keeps that much free
  /// below the canvas. Optional, like [canvasBodyKey]; without it the editor
  /// keeps room for the tallest panel.
  final ValueNotifier<double>? canvasToolPanelHeightNotifier;

  /// Knows the box the preview frame fills on the canvas — the part of the
  /// video the export keeps, which a timeline clip's mask is measured in.
  /// Optional, like [canvasBodyKey].
  final VideoEditorFrameTracker? clipFrameTracker;

  /// Whether the canvas has handed its preview decoders to an export, or to a
  /// screen that took them through [previewDecoders].
  ///
  /// Set once Done has covered the editor with the metadata screen, and
  /// cleared only after the editor is back and that export has finished, so
  /// the clips stay on their posters for any part of the render the user
  /// returns during. Each detached clip gives its player back meanwhile: the
  /// export decodes every detached clip at once, and a player left open is a
  /// decoder the device cannot give the export (#10141). Optional, like
  /// [canvasBodyKey].
  final ValueNotifier<bool>? previewReleasedNotifier;

  /// Lets a screen over the editor take the previews' decoders for a render of
  /// its own. Optional, like [canvasBodyKey].
  final EditorPreviewDecoders? previewDecoders;

  /// Whether the canvas' layers are being captured into the images the export
  /// draws into the video's frames.
  ///
  /// A layer that shows the canvas something else than the frames show draws
  /// what goes into the frames while this is `true`: a countdown counts down
  /// on the canvas, but its date goes into the frames, as a time left there
  /// would be wrong a second after posting. Optional, like [canvasBodyKey].
  final ValueNotifier<bool>? layerCaptureNotifier;

  /// The canvas's latest placement of dual-camera takes as picture-in-picture
  /// layers, while it may still be running.
  ///
  /// It waits for each take's poster and proof, a few seconds after a take.
  /// Done waits for it, as the export captures only the layers placed by
  /// then. Optional, like [canvasBodyKey].
  final ValueNotifier<Future<void>?>? secondaryCameraPlacementNotifier;

  /// Times the editor's open until it is usable; the canvas reports how its
  /// first clip load went. Optional, like [canvasBodyKey].
  final EditorReadyTrace? readyTrace;

  /// Callback to open the text editor.
  final Future<TextLayer?> Function([TextLayer? layer]) onAddEditTextLayer;

  /// Awaits the entrance transition of a screen pushed over the editor, using a
  /// context **above** the canvas's nested `Navigator` so the editor route's
  /// `secondaryAnimation` is actually driven by the push. Provided by the
  /// screen; the canvas falls back to its own (nested) context when absent
  /// (e.g. in isolated widget tests that never navigate).
  final Future<void> Function()? awaitPushCoverTransition;

  /// FittedBox scale factor between bodySize and renderSize.
  double get fittedBoxScale => canvasGeometry.fittedBoxScale;

  /// The single model of the canvas's current render and fit geometry.
  VideoEditorCanvasGeometry get canvasGeometry => VideoEditorCanvasGeometry(
    bodySize: bodySizeNotifier.value,
    originalAspectRatio: originalClipAspectRatio,
    targetAspectRatio: targetClipAspectRatio,
  );

  /// The unscaled surface layers are laid out on.
  ///
  /// A layer's `width` is in these coordinates — `LayerWidgetCustomItem` sizes
  /// it as `SizedBox(width: layer.width * layer.scale)` — so a layer as wide as
  /// this exactly spans the video. Deriving a layer width from the body size
  /// instead is off by `targetSize / bodySize`, which is why a "80% of the
  /// canvas" layer came out wider than the video it sat on.
  Size get canvasRenderSize => canvasGeometry.renderSize;

  /// Calculates the visible target area fitted inside [bodySize].
  static Size calculateTargetSize(Size bodySize, double targetAspectRatio) =>
      VideoEditorCanvasGeometry.targetSizeFor(bodySize, targetAspectRatio);

  /// Calculates the FittedBox scale factor for a given body size and aspect
  /// ratio.
  ///
  /// Reads the same [VideoEditorCanvasGeometry] the canvas lays itself out
  /// with, so a layer compensating for the transform can never disagree with
  /// the transform the canvas applies.
  static double calculateFittedBoxScale(
    Size bodySize,
    double aspectRatio, {
    double? targetAspectRatio,
  }) => VideoEditorCanvasGeometry(
    bodySize: bodySize,
    originalAspectRatio: aspectRatio,
    targetAspectRatio: targetAspectRatio,
  ).fittedBoxScale;

  /// The canvas body's rectangle in global (screen) coordinates.
  ///
  /// `null` when no [canvasBodyKey] was provided or the canvas is not mounted.
  Rect? get canvasBodyRect {
    final box = canvasBodyKey?.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// Returns the [ProImageEditorState] if available.
  ProImageEditorState? get editor => editorOverride ?? editorKey.currentState;

  /// Returns the [ProImageEditorState], throwing a descriptive error if null.
  ///
  /// Use this in gesture handlers and callbacks where the editor is expected
  /// to exist. Provides a clear message instead of a bare null-check failure.
  ProImageEditorState get requireEditor {
    final state = editor;
    assert(
      state != null,
      'VideoEditorScope.requireEditor called but '
      'ProImageEditorState is not mounted. '
      'This can happen if a gesture resolves after a route pop.',
    );
    return state!;
  }

  /// Returns the [FilterEditorState] if available.
  FilterEditorState? get filterEditor => editor?.filterEditor.currentState;

  /// Returns the [TuneEditorState] if available.
  TuneEditorState? get tuneEditor => editor?.tuneEditor.currentState;

  /// Returns the [PaintEditorState] if available.
  PaintEditorState? get paintEditor => editor?.paintEditor.currentState;

  /// Gets the nearest [VideoEditorScope] from the widget tree.
  ///
  /// Throws if no [VideoEditorScope] is found.
  static VideoEditorScope of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'No VideoEditorScope found in context');
    return scope!;
  }

  /// Gets the nearest [VideoEditorScope], or `null` when there is none.
  ///
  /// For widgets that also render outside the editor. A detached clip's layer
  /// widget is one: the draft render path rebuilds every layer from its
  /// exported map, with no editor around it.
  static VideoEditorScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<VideoEditorScope>();

  /// Checks if the given position is over the remove area.
  bool isOverRemoveArea(Offset globalPosition) {
    final renderBox =
        removeAreaKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return false;

    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;
    final rect = Rect.fromLTWH(
      position.dx,
      position.dy,
      size.width,
      size.height,
    );

    return rect.contains(globalPosition);
  }

  @override
  bool updateShouldNotify(VideoEditorScope oldWidget) =>
      editorKey != oldWidget.editorKey ||
      removeAreaKey != oldWidget.removeAreaKey ||
      originalClipAspectRatio != oldWidget.originalClipAspectRatio ||
      targetClipAspectRatio != oldWidget.targetClipAspectRatio ||
      canvasBodyKey != oldWidget.canvasBodyKey ||
      zoomMatrixNotifier != oldWidget.zoomMatrixNotifier ||
      liveVolumeNotifier != oldWidget.liveVolumeNotifier ||
      cancelLiveVolumePreview != oldWidget.cancelLiveVolumePreview ||
      liveEqualizerNotifier != oldWidget.liveEqualizerNotifier ||
      liveClipMaskNotifier != oldWidget.liveClipMaskNotifier ||
      liveClipKeyframesNotifier != oldWidget.liveClipKeyframesNotifier ||
      liveCaptionTrackNotifier != oldWidget.liveCaptionTrackNotifier ||
      canvasToolPanelHeightNotifier !=
          oldWidget.canvasToolPanelHeightNotifier ||
      clipFrameTracker != oldWidget.clipFrameTracker ||
      previewReleasedNotifier != oldWidget.previewReleasedNotifier ||
      previewDecoders != oldWidget.previewDecoders ||
      layerCaptureNotifier != oldWidget.layerCaptureNotifier ||
      readyTrace != oldWidget.readyTrace;
}
