// ABOUTME: State for InstagramStoryShareCubit.

part of 'instagram_story_share_cubit.dart';

/// Where a share to Instagram Stories stands.
enum InstagramStoryShareStatus {
  /// Fetching the video.
  downloading,

  /// Rendering the Divine watermark onto it.
  watermarking,

  /// Handing the video to Instagram.
  opening,

  /// Instagram was asked to open; the story is now the user's to post there.
  opened,

  /// Stopped by the user before the video was handed to Instagram.
  cancelled,

  /// The video could not be prepared, or Instagram could not be opened.
  failure,
}

/// The state of one share to Instagram Stories.
class InstagramStoryShareState extends Equatable {
  const InstagramStoryShareState({
    this.status = InstagramStoryShareStatus.downloading,
  });

  final InstagramStoryShareStatus status;

  @override
  List<Object?> get props => [status];
}
