// ABOUTME: Cubit driving manual crossposting of one video from the share flow
// ABOUTME: Loads connections, submits jobs, then polls until terminal states

import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:openvine/blocs/video_crosspost/video_crosspost_state.dart';
import 'package:openvine/models/tiktok_review.dart';
import 'package:openvine/repositories/crossposting_repository.dart';
import 'package:openvine/services/crossposting_api_client.dart';
import 'package:unified_logger/unified_logger.dart';

class VideoCrosspostCubit extends Cubit<VideoCrosspostState> {
  VideoCrosspostCubit({
    required CrosspostingRepository repository,
    required String eventId,
    List<CrosspostingConnection>? initialConnections,
    Duration pollInterval = const Duration(seconds: 3),
    Duration pollTimeout = const Duration(minutes: 5),
  }) : _repository = repository,
       _eventId = eventId,
       _pollInterval = pollInterval,
       _pollTimeout = pollTimeout,
       super(
         initialConnections == null
             ? const VideoCrosspostState()
             : VideoCrosspostState(
                 status: VideoCrosspostStatus.ready,
                 connections: initialConnections,
                 selectedPlatforms: {
                   for (final connection in initialConnections)
                     if (connection.isConnected) connection.platform.wireName,
                 },
               ),
       );

  final CrosspostingRepository _repository;
  final String _eventId;
  final Duration _pollInterval;
  final Duration _pollTimeout;

  Timer? _pollTimer;
  bool _pollInFlight = false;
  final _submissionCancelled = Completer<void>();

  Future<void> loadConnections() async {
    emit(state.copyWith(status: VideoCrosspostStatus.loadingConnections));
    try {
      final connections = await _repository.getConnections();
      if (isClosed) return;
      emit(
        state.copyWith(
          status: VideoCrosspostStatus.ready,
          connections: connections,
          selectedPlatforms: {
            for (final connection in connections)
              if (connection.isConnected) connection.platform.wireName,
          },
        ),
      );
    } on CrosspostingApiException catch (e, stackTrace) {
      Log.error(
        'Failed to load crossposter connections',
        name: 'VideoCrosspostCubit',
        error: e,
        stackTrace: stackTrace,
      );
      addError(e, stackTrace);
      if (isClosed) return;
      emit(state.copyWith(status: VideoCrosspostStatus.connectionsFailed));
    }
  }

  void togglePlatform(String platform) {
    if (state.status != VideoCrosspostStatus.ready) return;
    final selected = {...state.selectedPlatforms};
    if (!selected.remove(platform)) selected.add(platform);
    emit(state.copyWith(selectedPlatforms: selected));
  }

  void confirmYouTube(YouTubeAudience audience) {
    final channel = state.youtubeChannel;
    final id = channel?.externalAccountId;
    if (state.status != VideoCrosspostStatus.ready ||
        channel == null ||
        id == null ||
        id.trim().isEmpty) {
      return;
    }
    emit(
      state.copyWith(
        youtube: (
          eventId: _eventId,
          connectionId: channel.id,
          channelId: id,
          audience: audience,
        ),
      ),
    );
  }

  /// Fires the crosspost request and starts polling; returns before polling
  /// ends. Safe to call again after a failure.
  Future<void> submit({
    TikTokConfirmation? confirmation,
    YouTubeConfirmation? youtube,
  }) async {
    if (isClosed ||
        (state.status != VideoCrosspostStatus.ready &&
            state.status != VideoCrosspostStatus.submitFailed)) {
      return;
    }
    final platforms = state.selectedPlatforms.toList();
    if (platforms.isEmpty) return;
    final reviewed = youtube ?? state.youtube;
    final channel = state.youtubeChannel;
    if (platforms.contains('youtube') &&
        (reviewed == null ||
            channel == null ||
            reviewed.eventId != _eventId ||
            reviewed.connectionId != channel.id ||
            reviewed.channelId != channel.externalAccountId)) {
      emit(
        state.copyWith(
          status: VideoCrosspostStatus.submitFailed,
          submitError: VideoCrosspostSubmitError.reviewAgain,
        ),
      );
      return;
    }
    emit(state.copyWith(status: VideoCrosspostStatus.submitting));
    try {
      final jobs = await _repository.createCrossposts(
        eventId: _eventId,
        platforms: platforms,
        confirmation: confirmation,
        youtube: reviewed,
        cancelled: _submissionCancelled.future,
      );
      if (isClosed || jobs == null) return;
      _onJobsUpdated(jobs);
    } on CrosspostingApiException catch (e, stackTrace) {
      Log.error(
        'Crosspost submit failed',
        name: 'VideoCrosspostCubit',
        error: e,
        stackTrace: stackTrace,
      );
      addError(e, stackTrace);
      if (isClosed) return;
      emit(
        state.copyWith(
          status: VideoCrosspostStatus.submitFailed,
          submitError: _submitErrorFor(e),
        ),
      );
    }
  }

  void _onJobsUpdated(List<CrosspostJob> jobs) {
    final pending = jobs.any((j) => j.status.isPending);
    emit(
      state.copyWith(
        status: pending
            ? VideoCrosspostStatus.polling
            : VideoCrosspostStatus.finished,
        jobs: jobs,
      ),
    );
    if (pending) {
      _startPolling();
    } else {
      _stopPolling();
    }
  }

  void _startPolling() {
    if (_pollTimer != null) return;
    final maxTicks =
        _pollTimeout.inMilliseconds ~/
        (_pollInterval.inMilliseconds == 0 ? 1 : _pollInterval.inMilliseconds);
    var ticks = 0;
    // Timer-based polling: the crossposter has no push channel for job
    // progress, so the client refreshes on a fixed cadence.
    _pollTimer = Timer.periodic(_pollInterval, (_) async {
      ticks += 1;
      if (ticks > maxTicks) {
        _stopPolling();
        if (!isClosed && state.hasPendingJobs) {
          emit(
            state.copyWith(
              status: VideoCrosspostStatus.finished,
              pollTimedOut: true,
            ),
          );
        }
        return;
      }
      // Remote signers may take longer than the polling interval. Keep the
      // timeout ticking, but never queue another signing request.
      if (_pollInFlight) return;
      _pollInFlight = true;
      try {
        final videoJobs = await _repository.getCrossposts(eventId: _eventId);
        if (isClosed || _pollTimer == null) return;
        // The GET lists jobs for the entire video, not just this submission.
        final byId = {for (final job in videoJobs) job.id: job};
        _onJobsUpdated([
          for (final job in state.jobs) byId[job.id] ?? job,
        ]);
      } on CrosspostingPassiveSigningUnavailable catch (error) {
        if (isClosed || _pollTimer == null) return;
        // A remote signer can recover on the next tick without opening UI.
        if (error.retryable) return;
        // Jobs already accepted by the server continue without monitoring.
        _stopPolling();
        emit(state.copyWith(status: VideoCrosspostStatus.finished));
      } on CrosspostingApiException catch (e, stackTrace) {
        // Transient poll failure — keep the timer running and retry on
        // the next tick.
        Log.warning(
          'Crosspost poll failed, will retry: $e',
          name: 'VideoCrosspostCubit',
        );
        addError(e, stackTrace);
      } finally {
        _pollInFlight = false;
      }
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  VideoCrosspostSubmitError _submitErrorFor(CrosspostingApiException e) =>
      switch (e) {
        CrosspostingPassiveSigningUnavailable() =>
          VideoCrosspostSubmitError.signingUnavailable,
        _ => _submitErrorForCode(e.code),
      };

  VideoCrosspostSubmitError _submitErrorForCode(String? code) => switch (code) {
    'youtube_channel_changed' ||
    'tiktok_confirmation_changed' => VideoCrosspostSubmitError.reviewAgain,
    'not_owner' => VideoCrosspostSubmitError.notOwner,
    'not_eligible' => VideoCrosspostSubmitError.notEligible,
    'not_connected' => VideoCrosspostSubmitError.notConnected,
    'unauthorized' => VideoCrosspostSubmitError.unauthorized,
    _ => VideoCrosspostSubmitError.network,
  };

  @override
  Future<void> close() {
    if (!_submissionCancelled.isCompleted) _submissionCancelled.complete();
    _stopPolling();
    return super.close();
  }
}
