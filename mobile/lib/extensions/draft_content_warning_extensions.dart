// ABOUTME: The content warnings a draft is published with: the creator's own
// ABOUTME: picks plus the ones its effects or its flash check make mandatory.

import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';

/// Content warnings derived from what a draft's edit contains.
extension DraftContentWarnings on DivineVideoDraft {
  /// The content warnings the draft makes mandatory: the ones its video
  /// effects require, read from the same editor metadata the render uses
  /// (see [requiredContentLabelsForEffects]), and the ones the flash check of
  /// its final render requires (see [measuredContentWarningsFor]).
  Set<ContentLabel> get requiredContentWarnings {
    final measured = measuredContentWarningsFor(finalRenderedClip);
    final meta = editorEditingParameters['meta'];
    if (meta is! Map) return measured;
    final effects = meta[VideoEditorConstants.effectsStateHistoryKey];
    return {
      ...requiredContentLabelsForEffects(
        videoEffectsFromMeta(effects),
        customEffects: customVideoEffectsFromMeta(effects),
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

/// The content warnings the flash check of the final render [render] makes
/// mandatory: flashing lights when it found the video flashing beyond WCAG
/// 2.3.1, whether from an effect or from what was filmed.
Set<ContentLabel> measuredContentWarningsFor(DivineVideoClip? render) =>
    (render?.flashCheck?.flashes ?? false)
    ? const {ContentLabel.flashingLights}
    : const {};
