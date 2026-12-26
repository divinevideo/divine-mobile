// ABOUTME: State for DmTypingPreferenceCubit, the typing indicators switch.

import 'package:equatable/equatable.dart';

/// Outcome of the most recent save of the typing indicators choice.
///
/// [failure] drives the "couldn't save" message; it is not a load state, so
/// the switch stays interactive and the person can try again.
enum DmTypingPreferenceSaveStatus { idle, saving, failure }

/// State for `DmTypingPreferenceCubit`.
class DmTypingPreferenceState extends Equatable {
  const DmTypingPreferenceState({
    this.sharesTyping = false,
    this.saveStatus = DmTypingPreferenceSaveStatus.idle,
  });

  /// The choice in force, read from the preference service rather than echoed
  /// from the switch, so a refused save cannot render as accepted.
  final bool sharesTyping;

  final DmTypingPreferenceSaveStatus saveStatus;

  DmTypingPreferenceState copyWith({
    bool? sharesTyping,
    DmTypingPreferenceSaveStatus? saveStatus,
  }) {
    return DmTypingPreferenceState(
      sharesTyping: sharesTyping ?? this.sharesTyping,
      saveStatus: saveStatus ?? this.saveStatus,
    );
  }

  @override
  List<Object?> get props => [sharesTyping, saveStatus];
}
