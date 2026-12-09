// ABOUTME: Rebuilds invalidated renders before publishing while keeping the
// ABOUTME: identity that started the render authoritative across async work.

import 'package:openvine/models/divine_video_draft.dart';

/// Returns a current render, or null when the account changed while rendering.
/// Render failures propagate only while the original identity still owns them.
Future<DivineVideoDraft?> recoverLegacyDraftRender(
  DivineVideoDraft draft, {
  required String? Function() currentPubkey,
  required Future<DivineVideoDraft> Function(DivineVideoDraft)? render,
}) async {
  if (draft.finalRenderVersion == DivineVideoDraft.currentFinalRenderVersion) {
    return draft;
  }
  if (render == null) {
    throw StateError('A legacy draft requires a fresh render before upload');
  }
  final owner = currentPubkey();
  late DivineVideoDraft rendered;
  try {
    rendered = await render(draft);
  } catch (_) {
    if (currentPubkey() != owner) return null;
    rethrow;
  }
  if (currentPubkey() != owner) return null;
  if (rendered.finalRenderedClip == null || rendered.hasStaleFinalRender) {
    throw StateError('Draft re-render did not produce a current final render');
  }
  return rendered;
}
