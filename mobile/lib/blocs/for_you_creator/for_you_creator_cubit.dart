// ABOUTME: Drives the reversible Show less action on creator profiles.
// ABOUTME: Keeps the previous label when a preference cannot be saved.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/repositories/for_you_creator_preferences.dart';

typedef ForYouCreatorState = ({bool reduced, bool saving, bool failed});

class ForYouCreatorCubit extends Cubit<ForYouCreatorState>
    with CloseGuardedEmit<ForYouCreatorState> {
  ForYouCreatorCubit(this._preferences, this._creator)
    : super((
        reduced: _preferences.contains(_creator),
        saving: false,
        failed: false,
      ));

  final ForYouCreatorPreferences _preferences;
  final String _creator;

  Future<void> toggle() async {
    if (state.saving || isClosed) return;
    final previous = state.reduced;
    emit((reduced: previous, saving: true, failed: false));
    var saved = false;
    try {
      saved = await _preferences.setReduced(_creator, reduced: !previous);
    } on Object catch (error, stackTrace) {
      if (!isClosed) addError(error, stackTrace);
    }
    emitIfOpen((
      reduced: saved ? !previous : previous,
      saving: false,
      failed: !saved,
    ));
  }
}
