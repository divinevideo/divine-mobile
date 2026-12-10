// ABOUTME: Cubit backing the typing indicators switch in
// ABOUTME: PrivacySettingsScreen (#11817).

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/dm_typing_preference/dm_typing_preference_state.dart';
import 'package:openvine/services/dm_typing_preference_service.dart';

/// Cubit backing the typing indicators tile in `PrivacySettingsScreen`.
///
/// Shows the choice [DmTypingPreferenceService] holds for one account and
/// writes the person's changes back to it. The screen re-creates the cubit
/// when the signed-in account changes. The service is disposed just before,
/// possibly with a save still pending, so the old cubit briefly outlives it.
class DmTypingPreferenceCubit extends Cubit<DmTypingPreferenceState>
    with CloseGuardedEmit<DmTypingPreferenceState> {
  DmTypingPreferenceCubit({required DmTypingPreferenceService service})
    : _service = service,
      super(DmTypingPreferenceState(sharesTyping: service.sharesTyping)) {
    _service.addListener(_onServiceChanged);
  }

  final DmTypingPreferenceService _service;

  void _onServiceChanged() {
    emitIfOpen(state.copyWith(sharesTyping: _service.sharesTyping));
  }

  /// Makes [value] the account's choice and stores it.
  ///
  /// A save the platform refuses puts the previous choice back and reports
  /// [DmTypingPreferenceSaveStatus.failure].
  Future<void> setSharesTyping(bool value) async {
    emitIfOpen(
      state.copyWith(saveStatus: DmTypingPreferenceSaveStatus.saving),
    );
    try {
      await _service.setSharesTyping(value);
      emitIfOpen(state.copyWith(saveStatus: DmTypingPreferenceSaveStatus.idle));
    } on Exception catch (error, stackTrace) {
      // A refused or failed save is expected, so it is not reportable.
      addError(error, stackTrace);
      emitIfOpen(
        state.copyWith(
          sharesTyping: _service.sharesTyping,
          saveStatus: DmTypingPreferenceSaveStatus.failure,
        ),
      );
    }
  }

  @override
  Future<void> close() {
    _service.removeListener(_onServiceChanged);
    return super.close();
  }
}
