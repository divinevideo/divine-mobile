part of 'private_video_cubit.dart';

enum PrivateVideoStatus {
  loading,
  loadFailure,

  /// The account hides no such video.
  notFound,
  ready,

  /// The video is being made public.
  publishing,

  /// The video could not be made public and is still hidden.
  publishFailure,

  /// Others may still see the post or open one of its files.
  notFullyHidden,

  /// Hiding whatever others may still see or open.
  lockingFiles,

  /// Everyone can see the video again.
  public,
}

/// State for the [PrivateVideoCubit].
class PrivateVideoState extends Equatable {
  const PrivateVideoState({
    this.status = PrivateVideoStatus.loading,
    this.entry,
  });

  final PrivateVideoStatus status;
  final PrivateVideo? entry;

  @override
  List<Object?> get props => [status, entry];
}
