import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_recorder/loop_start_frame/loop_start_frame_cubit.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_player.dart';

/// The picture that stands in for the video until the player shows it.
///
/// This is the frame the video starts on, so the player takes over without a
/// jump; until that frame is ready the canvas stays empty. A clip's thumbnail
/// is taken a moment into the file, so it only shows when there is no such
/// frame: it could not be extracted or decoded, the first clip no longer starts
/// on it, or the clip is a stop motion.
class VideoEditorThumbnail extends ConsumerWidget {
  const VideoEditorThumbnail({
    required this.contentSize,
    super.key,
  });

  final Size contentSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clip = ref.watch(
      clipManagerProvider.select((s) => s.firstClipOrNull),
    );
    if (clip == null) return const SizedBox.shrink();

    final thumbnail = _ClipThumbnail(clip: clip, contentSize: contentSize);
    final empty = SizedBox.fromSize(size: contentSize);

    return FittedBox(
      fit: .cover,
      child: switch (_startFrameOf(context, clip)) {
        LoopStartFrameExtracting() => empty,
        LoopStartFrameUnavailable() => thumbnail,
        LoopStartFrameExtracted(:final bytes) => Image.memory(
          bytes,
          cacheHeight: stopMotionStillCacheHeight(
            context,
            renderHeight: contentSize.height,
          ),
          frameBuilder: (_, image, frame, _) => frame == null ? empty : image,
          errorBuilder: (_, _, _) => thumbnail,
        ),
      },
    );
  }

  /// The frame [clip] starts on.
  ///
  /// It was taken as the editor opened, so there is none for a clip trimmed,
  /// replaced or reordered since. A stop motion needs none: its thumbnail
  /// already is its first still.
  LoopStartFrameState _startFrameOf(
    BuildContext context,
    DivineVideoClip clip,
  ) {
    if (clip.video == null) return const LoopStartFrameUnavailable();
    final cubit = context.watch<LoopStartFrameCubit?>();
    if (cubit == null || !cubit.startsLike(clip)) {
      return const LoopStartFrameUnavailable();
    }
    return cubit.state;
  }
}

/// The clip's own thumbnail, or a spinner while it has none.
class _ClipThumbnail extends StatelessWidget {
  const _ClipThumbnail({required this.clip, required this.contentSize});

  final DivineVideoClip clip;
  final Size contentSize;

  @override
  Widget build(BuildContext context) {
    final path = clip.thumbnailPath;
    if (path == null) {
      return SizedBox.fromSize(
        size: contentSize,
        child: Center(
          child: DivineCircularProgressIndicator(
            color: context.vineColors.accentPositive,
          ),
        ),
      );
    }
    return ClipThumbnailImage(
      path: path,
      // A stop-motion clip's thumbnail is a raw full-resolution camera
      // still (several MB decoded), and the stop-motion player decodes
      // the same file at this height right after — bounding the decode
      // keeps the placeholder from stalling on it, and both share one
      // image-cache entry instead of decoding twice.
      cacheHeight: stopMotionStillCacheHeight(
        context,
        renderHeight: contentSize.height,
      ),
      placeholder: SizedBox.fromSize(size: contentSize),
    );
  }
}
