// ABOUTME: Shows the captions being edited on the video editor's canvas.
// ABOUTME: Never writes editor history; ending it shows what is committed.

import 'package:flutter/widgets.dart';
import 'package:openvine/blocs/video_editor/captions_editor/captions_editor_cubit.dart';
import 'package:openvine/extensions/video_editor_extensions.dart';
import 'package:openvine/models/video_editor/caption_layer_mapping.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

/// Makes the layers that burn a track into the video, for the canvas as it is
/// right now. The map is [CaptionsEditorState.splitOrigins].
typedef CaptionLayersBuilder = List<Layer> Function(
  CaptionTrack track,
  Map<String, String> splitOrigins,
);

/// Previews an open captions session on the canvas: burned-in captions as
/// their layers, CC-only ones as the pill.
///
/// Nothing is committed: undo, drafts and exports keep the captions the
/// session opened with until it is confirmed.
class CaptionsLivePreview {
  /// Creates the preview on [editor]'s canvas.
  ///
  /// [liveTrack] feeds the pill. [buildLayers] makes the layers of burned-in
  /// captions for the canvas as it is, which changes with [canvasSize].
  CaptionsLivePreview({
    required this.editor,
    required this.liveTrack,
    required this.canvasSize,
    required this.buildLayers,
  }) {
    canvasSize.addListener(_onCanvasResized);
  }

  /// The editor whose canvas shows the captions.
  final ProImageEditorState editor;

  /// The captions the pill shows instead of the committed ones.
  final ValueNotifier<CaptionTrack?> liveTrack;

  /// The size of the canvas, which follows the captions panel.
  final ValueNotifier<Size> canvasSize;

  /// Makes the layers of a burned-in track.
  final CaptionLayersBuilder buildLayers;

  CaptionsEditorState? _state;
  Map<String, Layer> _shown = const {};
  bool _isResizeScheduled = false;
  bool _isEnded = false;

  /// Shows [state]'s captions.
  void show(CaptionsEditorState state) {
    if (_isEnded || state.status != CaptionsEditorStatus.ready) return;
    _state = state;
    liveTrack.value = state.committedTrack;
    _showLayers();
  }

  /// Shows the committed captions again.
  void end() {
    if (_isEnded) return;
    _isEnded = true;
    canvasSize.removeListener(_onCanvasResized);
    if (_state == null) return;
    liveTrack.value = null;
    if (editor.mounted) editor.endCaptionPreview();
  }

  void _showLayers() {
    final state = _state;
    if (state == null || !editor.mounted) return;
    final layers = [
      if (state.burnIn)
        ...buildLayers(state.committedTrack, state.splitOrigins),
    ];
    for (final layer in layers) {
      final shown = _shown[captionCueIdOf(layer)];
      if (shown == null) continue;
      // The canvas then updates the caption it shows instead of building a
      // new one on every keystroke.
      layer
        ..id = shown.id
        ..key = shown.key
        ..keyInternalSize = shown.keyInternalSize
        ..repaintBoundaryKey = shown.repaintBoundaryKey;
    }
    _shown = {for (final layer in layers) ?captionCueIdOf(layer): layer};
    editor.previewCaptionLayers(layers);
  }

  // The editor rescales the layers in its history with the canvas, not these.
  // The canvas reports its size while it lays out, so this waits for the end
  // of the frame.
  void _onCanvasResized() {
    if (_isResizeScheduled || !(_state?.burnIn ?? false)) return;
    _isResizeScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isResizeScheduled = false;
      if (!_isEnded) _showLayers();
    });
  }
}
