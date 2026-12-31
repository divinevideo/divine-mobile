// ABOUTME: Cubit backing the bell after a series' last episode: subscribe to
// ABOUTME: its new episodes through the viewer's public d=notify list.

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/notify_bell/notify_bell_cubit.dart';
import 'package:openvine/blocs/series_notify_bell/reportable_sites.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:people_lists_repository/people_lists_repository.dart';

/// Drives the bell that asks to be told about a series' next episode.
///
/// One cubit per (viewer, series) pair. The series is written to the
/// viewer's `d=notify` list as an `a` tag with its coordinate,
/// `30005:<creator>:<d>`, beside the creators they get new-post
/// notifications for. Like the profile bell it flips optimistically and
/// reverts when the publish fails, and it cannot be tapped while the list is
/// being read. When that read fails, a tap reads the list again.
class SeriesNotifyBellCubit extends Cubit<NotifyBellState>
    with CloseGuardedEmit<NotifyBellState> {
  /// Creates a [SeriesNotifyBellCubit].
  SeriesNotifyBellCubit({
    required NotifySubscriptionsRepository repository,
    required String viewerPubkey,
    required String seriesCoordinate,
  }) : _repository = repository,
       _viewerPubkey = viewerPubkey,
       _seriesCoordinate = seriesCoordinate,
       super(const NotifyBellState());

  final NotifySubscriptionsRepository _repository;
  final String _viewerPubkey;
  final String _seriesCoordinate;

  StreamSubscription<Set<String>>? _subscription;

  /// Tracks whether the viewer is subscribed, from the first read on.
  Future<void> load() async {
    _subscription ??= _repository
        .watchSeriesSubscriptions(ownerPubkey: _viewerPubkey)
        .listen(_onSubscriptionsChanged);
    await _readList();
  }

  /// Waits for the list to be read. The stream delivers it; a failed read has
  /// to be learned here.
  Future<void> _readList() async {
    try {
      await _repository.readSubscriptions(ownerPubkey: _viewerPubkey);
    } on NotifySubscriptionsUnavailableException catch (error) {
      // Another change may have loaded the list in the meantime.
      if (state.isInteractive) return;
      emitIfOpen(
        state.copyWith(
          status: NotifyBellStatus.unavailable,
          relayGap: error.gap,
        ),
      );
    }
  }

  void _onSubscriptionsChanged(Set<String> series) {
    // A save re-reads the list first, and that read still shows the bell as it
    // was before the tap.
    if (state.status == NotifyBellStatus.saving) return;
    emitIfOpen(
      state.copyWith(
        status: NotifyBellStatus.ready,
        isSubscribed: series.contains(_seriesCoordinate),
      ),
    );
  }

  /// Flips the bell, publishing the updated list, or reads the list again
  /// when it could not be read.
  ///
  /// A tap while an earlier one is being saved is published after it. Emits
  /// [NotifyBellStatus.subscribed] once the bell is on and its list published.
  /// Reverts and emits [NotifyBellStatus.failure] when the publish fails, so
  /// the bell never claims a subscription the relays never received.
  Future<void> toggle() async {
    if (state.status == NotifyBellStatus.unavailable) {
      emit(state.copyWith(status: NotifyBellStatus.checking));
      return _readList();
    }
    if (!state.isInteractive) return;

    final wasSaving = state.status == NotifyBellStatus.saving;
    var saved = state.isSubscribed;
    emit(state.copyWith(status: NotifyBellStatus.saving, isSubscribed: !saved));
    if (wasSaving) return;

    try {
      while (state.isSubscribed != saved) {
        final wanted = state.isSubscribed;
        final result = await _publish(subscribe: wanted);
        if (isClosed) return;
        if (result.status == PeopleListPublishStatus.failed) {
          emit(
            state.copyWith(
              status: NotifyBellStatus.failure,
              isSubscribed: saved,
              relayGap: result.relayGap,
            ),
          );
          return;
        }
        // submitted and noop both leave the list as the viewer wants it.
        saved = wanted;
      }
      emitIfOpen(
        state.copyWith(
          status: saved ? NotifyBellStatus.subscribed : NotifyBellStatus.ready,
        ),
      );
    } on Object catch (error, stackTrace) {
      if (isClosed) return;
      addError(
        Reportable(error, context: SeriesNotifyBellReportableSites.toggle),
        stackTrace,
      );
      emit(
        state.copyWith(status: NotifyBellStatus.failure, isSubscribed: saved),
      );
    }
  }

  Future<PeopleListPublishResult> _publish({required bool subscribe}) =>
      subscribe
      ? _repository.subscribeToSeries(
          ownerPubkey: _viewerPubkey,
          seriesCoordinate: _seriesCoordinate,
        )
      : _repository.unsubscribeFromSeries(
          ownerPubkey: _viewerPubkey,
          seriesCoordinate: _seriesCoordinate,
        );

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
