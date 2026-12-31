// ABOUTME: Knows whether Align loop can do anything for the current clips, from
// ABOUTME: a quick look at the video's first and last pictures.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:loop_alignment_repository/loop_alignment_repository.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/loop_unavailable_reason.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:uuid/uuid.dart';

part 'loop_availability_state.dart';

/// Tells the editor whether to offer Align loop.
///
/// Only a certain "no" makes it unavailable. While a check runs, and after one
/// that failed, the repair itself has to find out.
class LoopAvailabilityCubit extends Cubit<LoopAvailabilityState>
    with CloseGuardedEmit<LoopAvailabilityState> {
  LoopAvailabilityCubit({
    required LoopAlignmentRepository repository,
    String Function()? newTaskId,
  }) : _repository = repository,
       _newTaskId = newTaskId ?? const Uuid().v4,
       super(const LoopAvailabilityState());

  final LoopAlignmentRepository _repository;
  final String Function() _newTaskId;

  /// Checks [input], unless the same clip windows are known or being checked,
  /// and returns why aligning them leads nowhere, or `null` when it may help.
  Future<LoopUnavailableReason?> check(LoopRepairInput input) async {
    if (isClosed) return null;
    final footage = _footageOf(input);
    if (state.footage == footage) {
      if (state.isChecking) {
        final taskId = state.taskId;
        await stream.firstWhere(
          (next) => next.taskId != taskId,
          orElse: () => state,
        );
      }
      if (state.footage != footage) return null;
      if (state.outlook != null) return state.unavailableReason;
      if (isClosed || state.isChecking) return null;
    }
    _cancelRunning();
    final taskId = 'loop_outlook_${_newTaskId()}';
    emit(LoopAvailabilityState(footage: footage, taskId: taskId));
    LoopRepairOutlook? outlook;
    try {
      outlook = await _repository
          .outlook(input, taskId: taskId)
          .timeout(VideoEditorConstants.loopOutlookTimeout);
    } on LoopAlignmentCancelled {
      // Superseded or closed; whoever cancelled it owns the state.
    } catch (error, stackTrace) {
      _cancel(taskId);
      if (!isClosed) addError(error, stackTrace);
    }
    if (isClosed || state.taskId != taskId) return null;
    emitIfOpen(LoopAvailabilityState(footage: footage, outlook: outlook));
    return state.unavailableReason;
  }

  /// Takes over what a full repair of [input] found, which knows better than
  /// the quick look.
  void repairEnded(LoopRepairInput input, LoopRepairOutlook outlook) {
    if (isClosed) return;
    _cancelRunning();
    emit(LoopAvailabilityState(footage: _footageOf(input), outlook: outlook));
  }

  /// Forgets what is known, for clips that changed.
  void clipsChanged() {
    if (isClosed || state == const LoopAvailabilityState()) return;
    _cancelRunning();
    emit(const LoopAvailabilityState());
  }

  @override
  Future<void> close() {
    _cancelRunning();
    return super.close();
  }

  void _cancelRunning() {
    if (state.taskId case final taskId?) _cancel(taskId);
  }

  void _cancel(String taskId) => runDetached(
    _repository.cancel(taskId),
    'cancel the loop check',
    logName: 'LoopAvailabilityCubit',
    category: LogCategory.video,
  );

  /// Everything of [input] that decides the outlook. Layers, sounds and
  /// filters do not, so changing one keeps it.
  static String _footageOf(LoopRepairInput input) => [
    input.capability.name,
    for (final clip in input.clips) ...[
      clip.path,
      clip.sourceStart,
      clip.sourceEnd,
      clip.speed,
    ],
  ].join('\n');
}
