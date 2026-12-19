// ABOUTME: Holds one account's 30 Days of Divine progress for the UI: today's
// ABOUTME: quest, newly published awards and app-confirmed quest reports.

import 'dart:async';

import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:quest_repository/quest_repository.dart';

/// Where reading progress stands.
enum ThirtyDaysQuestStatus { initial, loading, success, failure }

/// Where the latest app-confirmed report from this cubit stands.
enum QuestReportStatus { idle, reporting, reported, notApplicable, failure }

class ThirtyDaysQuestState extends Equatable {
  const ThirtyDaysQuestState({
    this.status = ThirtyDaysQuestStatus.initial,
    this.progress,
    this.newAwards = const [],
    this.reportStatus = QuestReportStatus.idle,
  });

  final ThirtyDaysQuestStatus status;

  /// The newest progress, cached or live. Kept through a failed read.
  final QuestProgress? progress;

  /// Awards published since this cubit first saw the account's progress,
  /// until [ThirtyDaysQuestCubit.acknowledgeAwards].
  final List<QuestAward> newAwards;

  final QuestReportStatus reportStatus;

  /// Whether the quest should be shown at all.
  bool get isVisible => progress?.isVisible ?? false;

  /// Today's quest while the account is active and today is one of the 30
  /// days. Days 31 to 45 are catch-up days with no new quest.
  QuestDay? get todayQuest {
    final progress = this.progress;
    final today = progress?.today;
    if (progress == null ||
        progress.status != QuestStatus.active ||
        today == null) {
      return null;
    }
    return progress.days.firstWhereOrNull((day) => day.day == today);
  }

  ThirtyDaysQuestState copyWith({
    ThirtyDaysQuestStatus? status,
    QuestProgress? progress,
    List<QuestAward>? newAwards,
    QuestReportStatus? reportStatus,
  }) {
    return ThirtyDaysQuestState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      newAwards: newAwards ?? this.newAwards,
      reportStatus: reportStatus ?? this.reportStatus,
    );
  }

  @override
  List<Object?> get props => [status, progress, newAwards, reportStatus];
}

/// One account's 30 Days of Divine progress.
///
/// Built for one [QuestRepository], which belongs to one account; a new
/// account gets a new repository and so a new cubit.
///
/// Starts from the progress the repository already has: [loadProgress] does
/// not repeat it, so an offline read would otherwise leave nothing to show.
class ThirtyDaysQuestCubit extends Cubit<ThirtyDaysQuestState>
    with CloseGuardedEmit<ThirtyDaysQuestState> {
  ThirtyDaysQuestCubit({required QuestRepository questRepository})
    : _repository = questRepository,
      super(ThirtyDaysQuestState(progress: questRepository.currentProgress)) {
    _changes = _repository.progressChanges.listen(_apply);
  }

  final QuestRepository _repository;
  late final StreamSubscription<QuestProgress> _changes;

  /// Shows the cached progress, if any, then the live progress.
  ///
  /// A failed read keeps the progress already shown.
  Future<void> loadProgress() async {
    emitIfOpen(state.copyWith(status: ThirtyDaysQuestStatus.loading));
    try {
      await _repository.watchProgress().forEach(_apply);
      emitIfOpen(state.copyWith(status: ThirtyDaysQuestStatus.success));
    } on Exception catch (error, stackTrace) {
      // Network, auth and server failures are expected; not reportable.
      addError(error, stackTrace);
      emitIfOpen(state.copyWith(status: ThirtyDaysQuestStatus.failure));
    }
  }

  /// Reports the quest [action] completes, if the account has one open.
  Future<void> reportAppAction(QuestAppAction action) async {
    emitIfOpen(state.copyWith(reportStatus: QuestReportStatus.reporting));
    try {
      final day = await _repository.reportAppAction(action);
      emitIfOpen(
        state.copyWith(
          reportStatus: day == null
              ? QuestReportStatus.notApplicable
              : QuestReportStatus.reported,
        ),
      );
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      emitIfOpen(state.copyWith(reportStatus: QuestReportStatus.failure));
    }
  }

  /// Marks the announced awards as seen.
  void acknowledgeAwards() => emit(state.copyWith(newAwards: const []));

  /// The first progress is the baseline: its awards were published before
  /// this cubit and are not announced. Cached progress usually comes first,
  /// so awards published since the last read are still announced.
  void _apply(QuestProgress progress) {
    final previous = state.progress;
    final known = {
      for (final award in previous?.awards ?? const <QuestAward>[])
        award.awardEventId,
      for (final award in state.newAwards) award.awardEventId,
    };
    final earned = previous == null
        ? const <QuestAward>[]
        : progress.awards.where((a) => !known.contains(a.awardEventId));
    emitIfOpen(
      state.copyWith(
        progress: progress,
        newAwards: earned.isEmpty ? null : [...state.newAwards, ...earned],
      ),
    );
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
