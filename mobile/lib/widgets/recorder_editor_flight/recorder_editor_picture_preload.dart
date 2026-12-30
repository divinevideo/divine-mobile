// ABOUTME: Keeps the picture the editor opens with decoded while the recorder
// ABOUTME: is on top, so the picture is there when it takes off.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/recorder_start_frame_provider.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_opening.dart';

/// Shows nothing, but holds the decoded picture the recorder's first clip
/// opens the editor with.
///
/// Decoding it only at the tap can take longer than the editor needs to open,
/// and leaving the editor clears the image cache. The picture goes while
/// another screen covers the recorder.
class RecorderEditorPicturePreload extends ConsumerWidget {
  const RecorderEditorPicturePreload({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startFrame = ref.watch(recorderStartFrameProvider);
    final clip = ref.watch(
      clipManagerProvider.select((state) => state.firstClipOrNull),
    );
    if (clip == null || ModalRoute.isCurrentOf(context) == false) {
      return const SizedBox.shrink();
    }
    return FutureBuilder<void>(
      // A stop motion has no video to take the frame from.
      future: clip.video == null ? null : startFrame.of(clip),
      builder: (context, _) =>
          switch (RecorderEditorOpening.pictureOf(clip, startFrame)) {
            final picture? => Offstage(
              child: Image(
                image: RecorderEditorOpening.sized(picture, context),
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            null => const SizedBox.shrink(),
          },
    );
  }
}
