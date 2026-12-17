part of 'manage_series_episodes_cubit.dart';

enum ManageSeriesEpisodesStatus {
  /// The creator is arranging the episodes; nothing is saved yet.
  editing,

  /// The arrangement is being saved.
  saving,

  /// The arrangement is saved.
  success,

  /// The arrangement was not saved. It stays on screen to try again.
  failure,
}

class ManageSeriesEpisodesState extends Equatable {
  const ManageSeriesEpisodesState({
    required this.saved,
    required this.episodes,
    this.status = ManageSeriesEpisodesStatus.editing,
  });

  final ManageSeriesEpisodesStatus status;

  /// The series' episodes as it holds them, in its order.
  final List<String> saved;

  /// The episodes as the creator has arranged them, without the ones they
  /// took out.
  final List<String> episodes;

  bool get isSaving => status == ManageSeriesEpisodesStatus.saving;

  /// Whether there is anything to save.
  bool get hasChanges => !const ListEquality<String>().equals(saved, episodes);

  ManageSeriesEpisodesState copyWith({
    ManageSeriesEpisodesStatus? status,
    List<String>? saved,
    List<String>? episodes,
  }) => ManageSeriesEpisodesState(
    status: status ?? this.status,
    saved: saved ?? this.saved,
    episodes: episodes ?? this.episodes,
  );

  @override
  List<Object?> get props => [status, saved, episodes];
}
