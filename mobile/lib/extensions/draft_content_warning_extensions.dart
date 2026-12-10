// ABOUTME: The content warnings a draft is published with: the creator's own
// ABOUTME: picks plus the ones its effects, flash transitions or flash check
// ABOUTME: make mandatory.

import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/draft_edit_meta_extensions.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/utils/baked_flashing_effects.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show Layer;

/// Content warnings derived from what a draft's edit contains.
extension DraftContentWarnings on DivineVideoDraft {
  /// The content warnings the draft makes mandatory.
  ///
  /// Once its final render holds a flash check that decides (see
  /// [flashCheckDecides]), that measurement decides alone (see
  /// [measuredContentWarningsFor]). Until then, and when the check failed or
  /// passed over a crossing, its video effects decide as well, read from the same
  /// editor metadata the render uses (see [DraftEditMeta.editMeta] and
  /// [requiredContentLabelsForEffects]), and so do flashing effects baked
  /// into its clips, active detached layers or final render (see
  /// [bakedEffectContentWarningsFor]) and the flash transitions between its
  /// clips (see [transitionContentWarningsFor]); see [flashCheckDecides]
  /// for why.
  Set<ContentLabel> get requiredContentWarnings {
    final measured = measuredContentWarningsFor(finalRenderedClip);
    if (flashCheckDecides(finalRenderedClip)) return measured;
    final effects = editMeta[VideoEditorConstants.effectsStateHistoryKey];
    return {
      ...requiredContentLabelsForEffects(
        videoEffectsFromMeta(effects),
        customEffects: customVideoEffectsFromMeta(effects),
      ),
      ...bakedEffectContentWarningsFor(
        [finalRenderedClip, ...clips],
        layers: activeEditorHistoryLayers(editorStateHistory),
      ),
      ...transitionContentWarningsFor(
        clips,
        maxOutputDuration:
            maxOutputDuration ?? VideoEditorConstants.maxDuration,
      ),
      ...measured,
    };
  }

  /// The content warnings to publish: [contentWarnings], the creator's own
  /// picks, plus [requiredContentWarnings].
  Set<ContentLabel> get effectiveContentWarnings => {
    ...contentWarnings,
    ...requiredContentWarnings,
  };
}

/// Whether the final render [render] holds a flash check from the current
/// detector that alone decides the flashing lights warning: one that crossed
/// no threshold its classifier passed over.
///
/// The measurement replaces the flashing effects and flash transitions
/// because it sees what they actually do to the picture: a weak strobe stays
/// far below WCAG 2.3.1 and needs no warning. They still decide while the
/// check runs and when it failed, so a flash the editor added never posts
/// without a warning only because the decoder gave up. They decide as well
/// when the check's classifier passed over a crossing (`passedOver`): it
/// judges what was filmed, and can take a short burst of an editor strobe
/// for a changing picture.
bool flashCheckDecides(DivineVideoClip? render) {
  final check = render?.flashCheck;
  return check != null && check.isCurrent && !check.passedOver;
}

/// The content warnings flashes baked into [clips] or the detached video
/// layers among [layers] make mandatory while no flash check decides alone:
/// flashing lights when any of them carries
/// [DivineVideoClip.hasBakedFlashingEffects], which a flashing effect baked in
/// sets, and so does a flash transition a final render shows.
Set<ContentLabel> bakedEffectContentWarningsFor(
  Iterable<DivineVideoClip?> clips, {
  Iterable<Layer> layers = const [],
}) => hasBakedFlashingEffects(clips: clips, layers: layers)
    ? const {ContentLabel.flashingLights}
    : const {};

/// The content warnings the flash transitions between [clips] make mandatory
/// while no flash check decides alone: flashing lights when the exported
/// video, which stops at [maxOutputDuration], shows one (see
/// [showsFlashTransition]), as a flashing effect does.
///
/// A frames-only stop-motion clip is rendered to a video before the export,
/// which can lengthen it and move every flash after it, so the timeline of
/// [clips] cannot tell where those flashes land. With one, any flash
/// transition counts.
Set<ContentLabel> transitionContentWarningsFor(
  List<DivineVideoClip> clips, {
  Duration maxOutputDuration = VideoEditorConstants.maxDuration,
}) {
  final shows = clips.any((clip) => clip.isStopMotion)
      ? clips.any((clip) => clip.transition?.type.flashes ?? false)
      : showsFlashTransition(clips, maxOutputDuration: maxOutputDuration);
  return shows ? const {ContentLabel.flashingLights} : const {};
}

/// The content warnings the flash check of the final render [render] makes
/// mandatory: flashing lights when it found the video flashing beyond WCAG
/// 2.3.1, whether from an effect or from what was filmed.
Set<ContentLabel> measuredContentWarningsFor(DivineVideoClip? render) =>
    (render?.flashCheck?.flashes ?? false)
    ? const {ContentLabel.flashingLights}
    : const {};
