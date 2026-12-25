// ABOUTME: Keeps baked flashing-effect warnings with every video source in
// ABOUTME: a render, including detached layers in the active draft history.

import 'package:flutter/widgets.dart' show SizedBox;
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

/// Whether a timeline clip or a detached video layer has flashing effects
/// baked into its frames. Uses the composition pass's own video-layer
/// classification; metadata on a text layer or a rescued still does not count.
///
/// Only the mark is read, so resolving a relative filename needs no documents
/// directory or file access. A current successful final flash check still
/// decides whether a warning is required, at the warning caller.
bool hasBakedFlashingEffects({
  Iterable<DivineVideoClip?> clips = const [],
  Iterable<Layer> layers = const [],
}) =>
    clips.any((clip) => clip?.hasBakedFlashingEffects ?? false) ||
    layers.any(_layerHasBakedFlashingEffects);

bool _layerHasBakedFlashingEffects(Layer layer) {
  try {
    return DetachedClipLayerData.videoOf(
          layer,
          '',
        )?.clip.hasBakedFlashingEffects ??
        false;
  } on Object {
    // Unreadable media cannot be classified here. The composition pass still
    // owns rejecting a source it cannot render; a warning getter must not
    // crash the draft UI before it reaches that boundary.
    return false;
  }
}

/// The layers a saved draft actually shows, with SDK references and per-step
/// changes resolved. Undo/redo entries that are not active contribute nothing.
/// Unreadable history contributes no video here; the draft renderer separately
/// refuses history it cannot restore rather than publishing missing layers.
List<Layer> activeEditorHistoryLayers(Map<String, dynamic> history) {
  if (history.isEmpty) return const [];
  try {
    final imported = ImportStateHistory.fromMap(
      history,
      configs: ImportEditorConfigs(
        widgetLoader: (id, {meta}) => const SizedBox.shrink(),
      ),
    );
    final position = imported.editorPosition;
    if (position < 0 || position >= imported.stateHistory.length) {
      return const [];
    }
    return imported.stateHistory[position].layers;
  } on Object {
    return const [];
  }
}
