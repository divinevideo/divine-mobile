part of 'series_video_edit_cubit.dart';

/// Where getting a series ready for the editor stands.
enum SeriesVideoEditStatus {
  /// The episodes are being downloaded.
  downloading,

  /// The episodes are being made into clips.
  preparing,

  /// The draft is saved and can be opened.
  ready,

  /// An episode could not be downloaded.
  downloadFailed,

  /// The episodes could not be made into clips, or the draft not be saved.
  failed,

  /// The creator cancelled before the draft was ready.
  cancelled,
}

/// State of [SeriesVideoEditCubit].
class SeriesVideoEditState extends Equatable {
  /// Creates a [SeriesVideoEditState].
  const SeriesVideoEditState({
    this.status = SeriesVideoEditStatus.downloading,
    this.downloadedCount = 0,
    this.preparedCount = 0,
    this.draftId,
  });

  /// Where the preparation stands.
  final SeriesVideoEditStatus status;

  /// How many episodes are downloaded.
  final int downloadedCount;

  /// How many episodes are clips already.
  final int preparedCount;

  /// The draft to open, once [status] is [SeriesVideoEditStatus.ready].
  final String? draftId;

  /// Whether the preparation is under way.
  bool get isRunning =>
      status == SeriesVideoEditStatus.downloading ||
      status == SeriesVideoEditStatus.preparing;

  /// Copies this state with the given values replaced.
  SeriesVideoEditState copyWith({
    SeriesVideoEditStatus? status,
    int? downloadedCount,
    int? preparedCount,
    String? draftId,
  }) => SeriesVideoEditState(
    status: status ?? this.status,
    downloadedCount: downloadedCount ?? this.downloadedCount,
    preparedCount: preparedCount ?? this.preparedCount,
    draftId: draftId ?? this.draftId,
  );

  @override
  List<Object?> get props => [status, downloadedCount, preparedCount, draftId];
}
