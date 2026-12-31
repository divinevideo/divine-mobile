// ABOUTME: Cubit backing the profile bell — subscribe to a creator's posts.
// ABOUTME: Optimistic toggle that reverts when the list publish fails.

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/notify_bell/reportable_sites.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:people_lists_repository/people_lists_repository.dart';

part 'notify_bell_state.dart';

/// Drives the bell on a creator's profile.
///
/// One cubit per (viewer, creator) pair. Reads the viewer's `d=notify`
/// subscription list and toggles this creator in or out of it.
///
/// The bell flips with the tap instead of waiting for the relays, and goes
/// back to what was last saved when a change is refused. Quick taps are
/// therefore saved one after another.
class NotifyBellCubit extends Cubit<NotifyBellState>
    with CloseGuardedEmit<NotifyBellState> {
  NotifyBellCubit({
    required NotifySubscriptionsRepository repository,
    required String viewerPubkey,
    required String creatorPubkey,
  }) : _repository = repository,
       _viewerPubkey = viewerPubkey,
       _creatorPubkey = creatorPubkey,
       super(const NotifyBellState());

  final NotifySubscriptionsRepository _repository;
  final String _viewerPubkey;
  final String _creatorPubkey;

  StreamSubscription<Set<String>>? _subscription;

  /// Loads the current subscription state and tracks later changes.
  ///
  /// Watching (rather than a one-shot read) keeps two bells for the same
  /// creator in sync — e.g. the profile bell and a bell reached from a
  /// different route — and picks up an unfollow teardown published while
  /// this bell is mounted.
  ///
  /// The stream stays silent until the list has actually been read, so the
  /// bell holds [NotifyBellStatus.initial], and cannot be tapped, while that
  /// read is running. When it fails the bell is [NotifyBellStatus.unavailable]
  /// and a tap reads the list again. It never toggles an unverified "off":
  /// that would publish a replacement list containing only this creator.
  Future<void> load() async {
    _subscription ??= _repository
        .watchSubscriptions(ownerPubkey: _viewerPubkey)
        .listen(_onSubscriptionsChanged);
    await Future.wait([_readList(), _retryOutstandingTeardown()]);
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

  /// Republishes an unfollow teardown whose earlier publish failed.
  ///
  /// The bell is follow-gated, so once the viewer unfollows there is no bell
  /// left to retry from. Every bell mount therefore drains whatever removal
  /// is still outstanding for this viewer, whichever creator it belonged to.
  Future<void> _retryOutstandingTeardown() async {
    try {
      await _repository.reconcile(ownerPubkey: _viewerPubkey);
    } on Object catch (error, stackTrace) {
      if (isClosed) return;
      addError(
        Reportable(error, context: NotifyBellReportableSites.reconcile),
        stackTrace,
      );
    }
  }

  void _onSubscriptionsChanged(Set<String> creators) {
    // A save re-reads the list first, and that read still shows the bell as it
    // was before the tap.
    if (state.status == NotifyBellStatus.saving) return;
    emitIfOpen(
      state.copyWith(
        status: NotifyBellStatus.ready,
        isSubscribed: creators.contains(_creatorPubkey),
      ),
    );
  }

  /// Flips the bell, publishing the updated list, or reads the list again
  /// when it could not be read.
  ///
  /// A tap while an earlier one is being saved is published after it, even when
  /// the profile is left meanwhile. Reverts and emits
  /// [NotifyBellStatus.failure] when the publish fails, so the bell never
  /// claims a subscription the relays never received.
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
        if (result.status == PeopleListPublishStatus.failed) {
          emitIfOpen(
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
      emitIfOpen(state.copyWith(status: NotifyBellStatus.ready));
    } on Object catch (error, stackTrace) {
      if (isClosed) return;
      addError(
        Reportable(error, context: NotifyBellReportableSites.toggle),
        stackTrace,
      );
      emit(
        state.copyWith(status: NotifyBellStatus.failure, isSubscribed: saved),
      );
    }
  }

  Future<PeopleListPublishResult> _publish({required bool subscribe}) =>
      subscribe
      ? _repository.subscribe(
          ownerPubkey: _viewerPubkey,
          creatorPubkey: _creatorPubkey,
        )
      : _repository.unsubscribe(
          ownerPubkey: _viewerPubkey,
          creatorPubkey: _creatorPubkey,
        );

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
