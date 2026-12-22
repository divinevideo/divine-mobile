// ABOUTME: Decides whether a video's creator lets a viewer reuse it as a clip,
// ABOUTME: gating Add to clips and Remix in VideoContentActionsBloc and sheets.

import 'package:models/models.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';

/// Whether the viewer may remix [video], using it as a clip in their own post.
///
/// Videos are remixable unless the creator declined with
/// `allow_video_reuse=false`. Classic Vines and the viewer's own videos are
/// remixable whatever their tag says.
///
/// This decides from the tags at hand, which a compact REST list leaves out,
/// so it only decides whether to offer the action. The tap asks
/// `RemixConsentRepository.consentForVideo`, which also covers the creator's
/// account. The platform check is the caller's concern.
bool canRemixVideo({required VideoEvent video, required bool isOwnContent}) {
  return isOwnContent || video.isOpenToRemix;
}

/// Whether this platform can bring [video] into the clip library.
///
/// Only footage shot with the Divine camera may enter it, which cannot be
/// checked where C2PA cannot be read, such as on macOS. An archived Vine needs
/// no such check.
bool canImportIntoClips(VideoEvent video) =>
    video.isVerifiedArchive || ClipProvenanceVerifier.isSupportedPlatform;
