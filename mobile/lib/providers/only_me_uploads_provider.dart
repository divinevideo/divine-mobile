// ABOUTME: Whether "Only me" uploads the recording for its creator alone.
// ABOUTME: Otherwise that choice keeps it as a draft on the device.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/private_videos_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';

/// False while private videos are off, for a series or a challenge entry, and
/// for a recording with a poll or an RSVP: their own events would be public
/// ahead of the video.
final Provider<bool> onlyMeUploadsProvider = Provider.autoDispose<bool>((ref) {
  if (ref.watch(privateVideosRepositoryProvider) == null) return false;
  if (ref.watch(clipManagerProvider.select((s) => s.postsAsSeries))) {
    return false;
  }
  if (ref.watch(videoEditorProvider.notifier).challengeContext != null) {
    return false;
  }
  return ref.watch(
    videoEditorProvider.select(
      (s) =>
          s.stickerCredits.poll == null &&
          s.stickerCredits.calendarEvent == null,
    ),
  );
});
