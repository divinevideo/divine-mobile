// ABOUTME: Cubit behind awarding one of the viewer's own badges to the
// ABOUTME: person whose profile they are looking at.

import 'package:badge_repository/badge_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';

part 'profile_badge_award_state.dart';

/// Lists the viewer's badges and awards them to one recipient.
class ProfileBadgeAwardCubit extends Cubit<ProfileBadgeAwardState>
    with CloseGuardedEmit<ProfileBadgeAwardState> {
  /// Creates the cubit for awarding badges to [recipientPubkey].
  ProfileBadgeAwardCubit({
    required BadgeRepository repository,
    required String recipientPubkey,
  }) : _repository = repository,
       _recipientPubkey = recipientPubkey,
       super(const ProfileBadgeAwardState());

  final BadgeRepository _repository;
  final String _recipientPubkey;

  /// Loads the badges the viewer created and which of them the recipient
  /// already holds.
  Future<void> load() async {
    emit(
      state.copyWith(
        status: ProfileBadgeAwardStatus.loading,
        actionStatus: ProfileBadgeAwardActionStatus.idle,
      ),
    );
    try {
      // The created-badge rollup reads a capped window of every award the
      // viewer published, so an older award to this person can fall outside
      // it. The recipient-scoped read keeps such a badge marked as held.
      final badgesRead = _repository.loadCreatedBadges();
      final heldRead = _repository.loadCoordinatesAwardedTo(_recipientPubkey);
      // Future.wait rethrows the first original error, which keeps a
      // reportable one reportable; Record.wait would wrap it.
      await Future.wait<Object>([badgesRead, heldRead]);
      final badges = await badgesRead;
      final heldCoordinates = await heldRead;
      final awardedCoordinates = {
        ...heldCoordinates,
        for (final badge in badges)
          if (badge.recipientPubkeys.contains(_recipientPubkey))
            badge.coordinate,
      };
      emitIfOpen(
        state.copyWith(
          status: ProfileBadgeAwardStatus.loaded,
          badges: [
            for (final badge in badges)
              if (awardedCoordinates.contains(badge.coordinate))
                _withRecipient(badge)
              else
                badge,
          ],
          awardedCoordinates: awardedCoordinates,
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emitIfOpen(state.copyWith(status: ProfileBadgeAwardStatus.failure));
    }
  }

  /// Awards the badge at [coordinate] to the recipient.
  ///
  /// Does nothing while another award is publishing, or when the recipient
  /// already holds the badge: a second award event for the same person adds
  /// nothing but another notification.
  Future<void> award(String coordinate) async {
    if (state.isAwarding || state.awardedCoordinates.contains(coordinate)) {
      return;
    }
    final badgeCoordinate = BadgeCoordinate.parse(coordinate);
    if (badgeCoordinate == null) return;

    emit(
      state.copyWith(
        actionStatus: ProfileBadgeAwardActionStatus.awarding,
        actionCoordinate: coordinate,
      ),
    );
    try {
      await _repository.awardBadge(
        coordinate: badgeCoordinate,
        recipientPubkeys: [_recipientPubkey],
      );
      emitIfOpen(
        state.copyWith(
          actionStatus: ProfileBadgeAwardActionStatus.completed,
          // Count the new recipient too, so the row's summary agrees with
          // its Awarded button.
          badges: [
            for (final badge in state.badges)
              if (badge.coordinate == coordinate)
                _withRecipient(badge, newAwards: 1)
              else
                badge,
          ],
          awardedCoordinates: {...state.awardedCoordinates, coordinate},
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emitIfOpen(
        state.copyWith(actionStatus: ProfileBadgeAwardActionStatus.failure),
      );
    }
  }

  /// [badge] with the recipient among its holders, plus [newAwards] award
  /// events published here.
  CreatedBadgeViewData _withRecipient(
    CreatedBadgeViewData badge, {
    int newAwards = 0,
  }) {
    if (newAwards == 0 && badge.recipientPubkeys.contains(_recipientPubkey)) {
      return badge;
    }
    return CreatedBadgeViewData(
      definition: badge.definition,
      awardCount: badge.awardCount + newAwards,
      recipientPubkeys: Set<String>.unmodifiable({
        ...badge.recipientPubkeys,
        _recipientPubkey,
      }),
    );
  }
}
