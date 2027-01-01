import 'package:pro_video_editor/pro_video_editor.dart';

/// The clip transitions Divine draws itself, beside those pro_video_editor
/// brings.
///
/// A clip holds one as a [ClipTransition.custom] that names its [id], under
/// which the native `DivineClipTransitions` registers the shader that draws it
/// on Android, iOS and macOS. None of them flashes or takes a direction.
enum DivineClipTransition {
  /// Ink: the incoming clip runs into the picture like ink.
  ink('divine.ink', 'shaders/transition_ink.frag'),

  /// Broken glass: the outgoing clip cracks, and its shards fall away.
  glass('divine.glass', 'shaders/transition_glass.frag'),

  /// Water wave: a wave runs out from the middle and leaves the incoming clip
  /// behind it.
  wave('divine.wave', 'shaders/transition_wave.frag'),

  /// Smoke: smoke rolls up over the outgoing clip and thins out over the
  /// incoming one.
  smoke('divine.smoke', 'shaders/transition_smoke.frag');

  const DivineClipTransition(this.id, this.previewShader);

  /// The transition [transition] names, or `null` for one of the plugin's own
  /// and for an id this version of the app does not know.
  static DivineClipTransition? of(ClipTransition? transition) {
    final id = transition?.id;
    if (id == null) return null;
    for (final value in values) {
      if (value.id == id) return value;
    }
    return null;
  }

  /// The id its native renderer is registered under.
  final String id;

  /// The asset of the shader that draws its tile in the transition picker: the
  /// native one, over both frames.
  final String previewShader;
}
