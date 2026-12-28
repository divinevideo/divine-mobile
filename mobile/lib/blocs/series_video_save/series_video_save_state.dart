part of 'series_video_save_cubit.dart';

/// Where saving a series as one video stands.
enum SeriesVideoSaveStatus {
  /// The episodes are being downloaded.
  downloading,

  /// The episodes are being joined into one video.
  joining,

  /// The joined video is being saved to the gallery.
  saving,

  /// The joined video is in the gallery.
  saved,

  /// The gallery refused access. The joined video is kept, so trying again
  /// only saves it.
  permissionDenied,

  /// An episode could not be downloaded.
  downloadFailed,

  /// The episodes could not be joined, or the video could not be saved.
  failed,

  /// The viewer cancelled before the video was finished.
  cancelled,
}

/// State of [SeriesVideoSaveCubit].
class SeriesVideoSaveState extends Equatable {
  /// Creates a [SeriesVideoSaveState].
  const SeriesVideoSaveState({
    this.status = SeriesVideoSaveStatus.downloading,
    this.downloadedCount = 0,
    this.joinProgress = 0,
    this.filePath,
  });

  /// Where the save stands.
  final SeriesVideoSaveStatus status;

  /// How many episodes are downloaded.
  final int downloadedCount;

  /// How far the episodes are joined, from 0 to 1.
  final double joinProgress;

  /// The joined video, once there is one.
  final String? filePath;

  /// Whether the save is under way.
  bool get isRunning => switch (status) {
    SeriesVideoSaveStatus.downloading ||
    SeriesVideoSaveStatus.joining ||
    SeriesVideoSaveStatus.saving => true,
    SeriesVideoSaveStatus.saved ||
    SeriesVideoSaveStatus.permissionDenied ||
    SeriesVideoSaveStatus.downloadFailed ||
    SeriesVideoSaveStatus.failed ||
    SeriesVideoSaveStatus.cancelled => false,
  };

  /// Copies this state with the given values replaced.
  SeriesVideoSaveState copyWith({
    SeriesVideoSaveStatus? status,
    int? downloadedCount,
    double? joinProgress,
    String? filePath,
  }) => SeriesVideoSaveState(
    status: status ?? this.status,
    downloadedCount: downloadedCount ?? this.downloadedCount,
    joinProgress: joinProgress ?? this.joinProgress,
    filePath: filePath ?? this.filePath,
  );

  @override
  List<Object?> get props => [status, downloadedCount, joinProgress, filePath];
}
