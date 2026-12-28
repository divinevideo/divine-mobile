// ABOUTME: Adapts verified room activity and per-account unread state for Messages.
// ABOUTME: Owns its listener; the session provider owns the shared repositories.

import 'dart:async';

import 'package:concord_repository/concord_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';

class RoomsCubit extends Cubit<Map<String, RoomActivitySummary>>
    with CloseGuardedEmit<Map<String, RoomActivitySummary>> {
  RoomsCubit(this._repository) : super(_repository?.summaries ?? const {}) {
    final repository = _repository;
    _updates = repository?.changes.listen((_) {
      emitIfOpen(repository.summaries);
    });
  }

  final RoomActivityRepository? _repository;
  late final StreamSubscription<void>? _updates;

  Future<void> start() => _repository?.start() ?? Future.value();

  @override
  Future<void> close() async {
    await _updates?.cancel();
    return super.close();
  }
}
