// ABOUTME: Creates a series on its own, from Explore's Series tab, before it
// ABOUTME: has any episode, then follows the episodes added to it right after.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/models/video_series_selection.dart';

/// Creates the series a [NewVideoSeries] names and returns it, or null when
/// it was not created. The app wires it to `createSeriesForPublishProvider`.
typedef CreateSeries = Future<ExistingVideoSeries?> Function(
  NewVideoSeries request,
);

/// Where creating a series stands.
enum CreateSeriesStatus {
  /// Nothing sent yet.
  editing,

  /// The series is on its way to the relays.
  creating,

  /// No relay accepted the series, or this device could not keep it. It
  /// stays this way while the creator edits, until Next is tapped again.
  failed,

  /// A relay accepted the series and this device keeps it. The creator can
  /// now add episodes to it.
  created,
}

/// State of [CreateSeriesCubit].
class CreateSeriesState extends Equatable {
  /// Creates a [CreateSeriesState].
  const CreateSeriesState({
    this.status = CreateSeriesStatus.editing,
    this.series,
    this.addingEpisodes = false,
    this.hasEpisodes = false,
  });

  /// Where creating the series stands.
  final CreateSeriesStatus status;

  /// The created series, once [status] is [CreateSeriesStatus.created].
  final ExistingVideoSeries? series;

  /// Whether episodes are being added to the created series. The sheet stays
  /// open until they are.
  final bool addingEpisodes;

  /// Whether at least one episode was added to the created series, even when
  /// others failed. The series is then no longer empty.
  final bool hasEpisodes;

  @override
  List<Object?> get props => [status, series, addingEpisodes, hasEpisodes];
}

/// Creates one series, empty, through [CreateSeries].
class CreateSeriesCubit extends Cubit<CreateSeriesState>
    with CloseGuardedEmit<CreateSeriesState> {
  /// Creates the cubit with what creates a series.
  CreateSeriesCubit({required CreateSeries createSeries})
    : _createSeries = createSeries,
      super(const CreateSeriesState());

  final CreateSeries _createSeries;

  /// Creates [request], unless one is on its way or already created.
  Future<void> create(NewVideoSeries request) async {
    if (state.status == CreateSeriesStatus.creating ||
        state.status == CreateSeriesStatus.created) {
      return;
    }
    emit(const CreateSeriesState(status: CreateSeriesStatus.creating));
    // Logs its own failures and returns null for them.
    final created = await _createSeries(request);
    emitIfOpen(
      created == null
          ? const CreateSeriesState(status: CreateSeriesStatus.failed)
          : CreateSeriesState(
              status: CreateSeriesStatus.created,
              series: created,
            ),
    );
  }

  /// Records whether episodes are being added to the created series.
  void episodesAdding({required bool adding}) {
    if (state.status != CreateSeriesStatus.created) return;
    emitIfOpen(
      CreateSeriesState(
        status: state.status,
        series: state.series,
        addingEpisodes: adding,
        hasEpisodes: state.hasEpisodes,
      ),
    );
  }

  /// Records that the created series holds at least one episode.
  void episodesAdded() {
    if (state.status != CreateSeriesStatus.created || state.hasEpisodes) {
      return;
    }
    emitIfOpen(
      CreateSeriesState(
        status: state.status,
        series: state.series,
        addingEpisodes: state.addingEpisodes,
        hasEpisodes: true,
      ),
    );
  }
}
