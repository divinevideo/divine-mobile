// ABOUTME: Collects every canvas and audio ingredient of a rendered video
// ABOUTME: so its provenance covers the complete composition.

import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/services/video_editor/detached_clip_composite.dart';
import 'package:openvine/services/video_editor/video_editor_audio_render.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

/// The clips detached onto the canvas by [parameters], and the images and
/// sounds that go in besides: their chroma-key backdrops and sound tracks.
Future<({List<DivineVideoClip> layerClips, List<C2paEditSource> otherSources})>
videoRenderInputs(CompleteParameters? parameters) async {
  final layers = parameters?.capturedLayers ?? const [];
  final detached = layers.isEmpty
      ? const <DetachedClipExportLayer>[]
      : partitionDetachedClipLayers(
          layers,
          await getDocumentsPath(),
        ).detached;
  return (
    layerClips: [for (final layer in detached) layer.clip],
    otherSources: [
      for (final layer in detached) ...?layer.chromaKey?.backdropSources,
      ...renderAudioSources(parameters?.audioTracks ?? const []),
    ],
  );
}
