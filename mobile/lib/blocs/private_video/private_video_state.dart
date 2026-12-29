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

  /// Everyone can see the video.
  public,

  /// A video that was never posted is being deleted.
  deleting,
  deleteFailure,
  deleted,

  /// The video that was to be deleted went public after all, so it needs the
  /// deletion request of a posted video.
  deleteAsPosted,
}

/// State for the [PrivateVideoCubit].
class PrivateVideoState extends Equatable {
  const PrivateVideoState({
    this.status = PrivateVideoStatus.loading,
    this.entry,
  });

  final PrivateVideoStatus status;
  final PrivateVideo? entry;

  /// Whether a change is running that must end before the page may close.
  bool get isBusy =>
      status == PrivateVideoStatus.publishing ||
      status == PrivateVideoStatus.lockingFiles ||
      status == PrivateVideoStatus.deleting;

  @override
  List<Object?> get props => [status, entry];
}
