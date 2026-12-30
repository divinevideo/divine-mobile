// ABOUTME: Cubit behind the own-profile banner for a profile save that never
// ABOUTME: went out (#8389): shows a failed save and re-queues it on Retry.

import 'dart:async';

import 'package:db_client/db_client.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:profile_repository/profile_repository.dart';

enum PendingProfileSaveBannerStatus {
  /// No save is queued, or the queued one is still being sent.
  hidden,

  /// The background retry gave up on the queued save.
  failed,

  /// The user asked to send the failed save again.
  retrying,
}

class PendingProfileSaveBannerState extends Equatable {
  const PendingProfileSaveBannerState({
    this.status = PendingProfileSaveBannerStatus.hidden,
    this.unansweredRelays,
  });

  final PendingProfileSaveBannerStatus status;

  /// The relays whose silence held the save back on its last try, `null` when
  /// something else did.
  final UnansweredProfileRelays? unansweredRelays;

  @override
  List<Object?> get props => [status, unansweredRelays];
}

class PendingProfileSaveBannerCubit extends Cubit<PendingProfileSaveBannerState>
    with CloseGuardedEmit<PendingProfileSaveBannerState> {
  PendingProfileSaveBannerCubit({
    required ProfileRepository profileRepository,
    required String pubkey,
  }) : _repository = profileRepository,
       _pubkey = pubkey,
       super(const PendingProfileSaveBannerState()) {
    _subscription = _repository
        .watchPendingSave(_pubkey)
        .listen(_onSlot, onError: addError);
  }

  final ProfileRepository _repository;
  final String _pubkey;
  late final StreamSubscription<PendingProfileSaveEntry?> _subscription;

  void _onSlot(PendingProfileSaveEntry? entry) {
    final failed = entry?.status == PendingProfileSaveStatus.failed;
    // Until the re-queue lands, the slot still reads failed; keep Retrying.
    if (failed && state.status == PendingProfileSaveBannerStatus.retrying) {
      return;
    }
    final next = _stateFor(entry);
    if (next != state) emitIfOpen(next);
  }

  /// Sends the failed save again with a fresh retry budget.
  Future<void> retry() async {
    if (state.status != PendingProfileSaveBannerStatus.failed) return;
    final unansweredRelays = state.unansweredRelays;
    emit(
      PendingProfileSaveBannerState(
        status: PendingProfileSaveBannerStatus.retrying,
        unansweredRelays: unansweredRelays,
      ),
    );
    try {
      final requeued = await _repository.retryFailedPendingSave(_pubkey);
      // A re-queued save reaches the banner through the slot watch.
      if (requeued) return;
      emitIfOpen(_stateFor(await _repository.getPendingSave(_pubkey)));
    } on Object catch (e, stackTrace) {
      addError(e, stackTrace);
      emitIfOpen(
        PendingProfileSaveBannerState(
          status: PendingProfileSaveBannerStatus.failed,
          unansweredRelays: unansweredRelays,
        ),
      );
    }
  }

  PendingProfileSaveBannerState _stateFor(PendingProfileSaveEntry? entry) {
    if (entry == null || entry.status != PendingProfileSaveStatus.failed) {
      return const PendingProfileSaveBannerState();
    }
    return PendingProfileSaveBannerState(
      status: PendingProfileSaveBannerStatus.failed,
      unansweredRelays: _unansweredRelaysOf(entry),
    );
  }

  UnansweredProfileRelays? _unansweredRelaysOf(PendingProfileSaveEntry entry) {
    try {
      return PendingProfileSave.decode(entry.payloadJson).unansweredRelays;
    } on Object catch (e, stackTrace) {
      // A save that cannot be decoded fails every try too, and its failure
      // still has to be shown.
      addError(e, stackTrace);
      return null;
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
