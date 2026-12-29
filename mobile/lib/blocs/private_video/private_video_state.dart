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

  /// Making the video public failed and at least one file may still be open.
  filesLeftOpen,

  /// Re-locking the video's files after a failed publish attempt.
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
