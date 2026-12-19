// ABOUTME: Cubit that answers whether the viewer has created a badge, so a
// ABOUTME: surface offers "Award a badge" only to someone who has one to give.

import 'package:badge_repository/badge_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';

/// Whether the signed-in viewer has created at least one badge.
///
/// Starts from what the repository already knows, so someone who makes badges
/// sees the action at once from the second time on.
class BadgeCreatorCubit extends Cubit<bool> with CloseGuardedEmit<bool> {
  /// Creates the cubit over [repository].
  BadgeCreatorCubit({required BadgeRepository repository})
    : _repository = repository,
      super(repository.isKnownBadgeCreator);

  final BadgeRepository _repository;

  /// Reads whether the viewer has created a badge.
  ///
  /// A failed read keeps the current answer: awarding stays reachable from
  /// the full profile, so a missing shortcut needs no error.
  Future<void> load() async {
    try {
      emitIfOpen(await _repository.hasCreatedBadges());
    } on BadgeAccountUnavailableException {
      // Signed out: there is no account whose badges could be awarded.
      emitIfOpen(false);
    } catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }
}
