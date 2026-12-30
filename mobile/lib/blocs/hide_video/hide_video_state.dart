part of 'hide_video_cubit.dart';

enum HideVideoStatus { idle, hiding, hidden, failure }

/// State for the [HideVideoCubit].
class HideVideoState extends Equatable {
  const HideVideoState({
    this.status = HideVideoStatus.idle,
    this.filesAccess,
    this.failure,
  });

  final HideVideoStatus status;

  /// Who can still open the files, once [status] is [HideVideoStatus.hidden].
  final HiddenFilesAccess? filesAccess;

  /// Why the video is still public, when [status] is [HideVideoStatus.failure].
  final PrivateVideoFailure? failure;

  @override
  List<Object?> get props => [status, filesAccess, failure];
}
