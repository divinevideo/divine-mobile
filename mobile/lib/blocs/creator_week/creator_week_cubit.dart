// ABOUTME: Keeps weekly stats private to the active creator.
// ABOUTME: Rechecks the exact selected remix before navigating.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/features/creator_analytics/creator_week_repository.dart';

class CreatorWeekCubit extends Cubit<CreatorWeekReport>
    with CloseGuardedEmit<CreatorWeekReport> {
  CreatorWeekCubit({
    required this.repository,
    required this.owner,
    required this.isOwner,
    required this.loadedAt,
    required this.catalog,
    required this.complete,
  }) : super(const CreatorWeekReport());

  final CreatorWeekRepository repository;
  final String owner;
  final bool Function() isOwner;
  final DateTime loadedAt;
  final List<VideoEvent> catalog;
  final bool complete;

  bool _loading = false;
  final _shown = <CreatorAchievement>{};

  Future<void> load() async {
    await _refresh();
  }

  Future<bool> _refresh() async {
    if (_loading || isClosed) return false;
    if (!isOwner()) {
      emitIfOpen(const CreatorWeekReport());
      return false;
    }
    _loading = true;
    try {
      final report = await repository.load(
        owner: owner,
        now: loadedAt,
        catalog: catalog,
        complete: complete,
      );
      if (isClosed) return false;
      if (!isOwner()) {
        emitIfOpen(const CreatorWeekReport());
        return false;
      }
      final claimed = await repository.claimMilestones(owner, report);
      if (isClosed) return false;
      if (!isOwner()) {
        emitIfOpen(const CreatorWeekReport());
        return false;
      }
      // A recheck may remove a badge, but never repeats its presentation.
      _shown.addAll(claimed.achievements);
      return emitIfOpen(
        CreatorWeekReport(
          week: report.week,
          remixes: report.remixes,
          tenViewers: report.tenViewers,
          previous: claimed.previous.difference(_shown),
        ),
      );
    } finally {
      _loading = false;
    }
  }

  Future<VideoEvent?> verifyLatestRemix() async {
    final target = state.remixes.firstOrNull;
    if (target == null || !await _refresh()) return null;
    return state.remixes
        .where((v) => v.id == target.id && v.pubkey == target.pubkey)
        .firstOrNull;
  }
}
