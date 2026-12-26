part of 'video_save_cubit.dart';

/// Whether the video is in the viewer's bookmarks.
enum VideoSaveStatus {
  /// Not known: no bookmarks repository, or the list carries private items
  /// this client cannot read. Shown as not saved, since "Save" is the safe
  /// wording.
  unknown,

  /// The video is bookmarked.
  saved,

  /// The video is not bookmarked.
  notSaved,
}

/// State of [VideoSaveCubit].
class VideoSaveState extends Equatable {
  const VideoSaveState({
    this.status = VideoSaveStatus.unknown,
    this.isSaving = false,
    this.result,
  });

  final VideoSaveStatus status;

  /// Whether a toggle is running.
  final bool isSaving;

  /// The outcome of the latest toggle, for the UI to report once. Cleared
  /// when the next toggle starts.
  final VideoContentSaveResult? result;

  bool get isSaved => status == VideoSaveStatus.saved;

  VideoSaveState copyWith({
    VideoSaveStatus? status,
    bool? isSaving,
    VideoContentSaveResult? result,
    bool clearResult = false,
  }) {
    return VideoSaveState(
      status: status ?? this.status,
      isSaving: isSaving ?? this.isSaving,
      result: clearResult ? null : result ?? this.result,
    );
  }

  @override
  List<Object?> get props => [status, isSaving, result];
}
