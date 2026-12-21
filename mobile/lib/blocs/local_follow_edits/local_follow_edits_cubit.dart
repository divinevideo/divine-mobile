// ABOUTME: Remembers which accounts the viewer followed or unfollowed on this
// ABOUTME: device while a screen is open, whichever control made the edit

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:openvine/blocs/close_guard.dart';

/// The accounts the viewer has followed or unfollowed on this device since
/// this cubit was created.
///
/// A follow list also changes when it loads and when a relay sends a newer
/// one. Something that shows the effect of the viewer's own edit, such as a
/// follower count, reads this to tell an edit from the list arriving when the
/// edit came from a control with a bloc of its own.
class LocalFollowEditsCubit extends Cubit<Set<String>>
    with CloseGuardedEmit<Set<String>> {
  LocalFollowEditsCubit({required FollowRepository followRepository})
    : super(const {}) {
    _subscription = followRepository.localFollowEditStream.listen((pubkey) {
      if (state.contains(pubkey)) return;
      emitIfOpen({...state, pubkey});
    });
  }

  late final StreamSubscription<String> _subscription;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
