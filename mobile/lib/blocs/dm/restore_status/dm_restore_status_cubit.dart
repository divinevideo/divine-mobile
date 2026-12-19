// ABOUTME: Exposes app-scoped DM history-recovery status to screens that need
// ABOUTME: to qualify an empty view, so "no messages" is not asserted while
// ABOUTME: recovery is still in flight or stopped short of finishing.

import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:openvine/blocs/close_guard.dart';

/// Whether DM history recovery still owes the user messages.
class DmRestoreStatusState extends Equatable {
  const DmRestoreStatusState({
    this.isRestoring = false,
    this.hasAttempted = false,
    this.isComplete = true,
  });

  /// The status [repository] reports right now.
  DmRestoreStatusState.of(DmRepository repository)
    : this(
        isRestoring: repository.isRecoveringHistory,
        hasAttempted: repository.hasAttemptedHistoryRecovery,
        isComplete: repository.hasCompletedHistoryRecoveryBefore,
      );

  /// A recovery pass (reinstall backfill or failed-decrypt replay) is running.
  final bool isRestoring;

  /// History recovery has run, completed, or is running for this user.
  final bool hasAttempted;

  /// The history drain has completed cleanly for this user at least once, so
  /// a later forced recovery pass never re-qualifies an empty view (#8550).
  ///
  /// Defaults to `true` so a screen never claims history is missing before the
  /// repository has answered — the same fail-open stance as
  /// [DmRepository.hasCompletedHistoryRecoveryBefore], which returns `true`
  /// when it has no sync state or pubkey to consult.
  final bool isComplete;

  /// Whether an empty view might simply not have its messages yet.
  bool get mayBeIncomplete => isRestoring || (hasAttempted && !isComplete);

  @override
  List<Object?> get props => [isRestoring, hasAttempted, isComplete];
}

/// Publishes [DmRepository]'s app-scoped recovery signals as bloc state.
///
/// Deliberately separate from `ConversationBloc` rather than a third stream in
/// its `combineLatest`. That bloc's emission sequence is contract — its tests
/// pin exact `[loading, loaded]` lists and mark-as-read call counts — and
/// recovery status is app-scoped, not per-conversation, so folding it in would
/// couple two different lifetimes for no gain.
class DmRestoreStatusCubit extends Cubit<DmRestoreStatusState>
    with CloseGuardedEmit<DmRestoreStatusState> {
  DmRestoreStatusCubit({required DmRepository dmRepository})
    : _dmRepository = dmRepository,
      super(DmRestoreStatusState.of(dmRepository)) {
    // `historyRecoveryStream` does not replay, hence the constructor seed above.
    _subscription = _dmRepository.historyRecoveryStream.listen((isRestoring) {
      // Re-read the persisted completion record on every tick: it is what
      // actually gates the request split. A deferred first-ever drain leaves
      // it false, while a later forced recovery pass keeps it true once an
      // earlier drain has completed cleanly.
      emitIfOpen(
        DmRestoreStatusState(
          isRestoring: isRestoring,
          hasAttempted: _dmRepository.hasAttemptedHistoryRecovery,
          isComplete: _dmRepository.hasCompletedHistoryRecoveryBefore,
        ),
      );
    });
  }

  final DmRepository _dmRepository;
  late final StreamSubscription<bool> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
