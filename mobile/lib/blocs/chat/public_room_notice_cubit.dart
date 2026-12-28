// ABOUTME: Remembers that the public-room notice in Messages was closed.
// ABOUTME: Test and real rooms say different things, so each is remembered apart.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether the public-room notice above the room list was closed for good.
class PublicRoomNoticeCubit extends Cubit<bool> {
  /// Reads the stored choice from [sharedPreferences] synchronously.
  PublicRoomNoticeCubit({
    required SharedPreferences sharedPreferences,
    required bool isTest,
  }) : this._(
         sharedPreferences,
         isTest ? testNoticeDismissedKey : publicNoticeDismissedKey,
       );

  PublicRoomNoticeCubit._(this._prefs, this._key)
    : super(_prefs.getBool(_key) ?? false);

  /// Set once the notice about the public test rooms was closed.
  static const testNoticeDismissedKey = 'rooms_test_notice_dismissed';

  /// Set once the notice about the real rooms, which also covers Discord, was
  /// closed.
  static const publicNoticeDismissedKey = 'rooms_public_notice_dismissed';

  /// Being told once is about the person holding the phone, not an account.
  static const List<String> deviceScopedPrefsKeys = [
    testNoticeDismissedKey,
    publicNoticeDismissedKey,
  ];

  final SharedPreferences _prefs;
  final String _key;

  /// Closes the notice and keeps it closed on this device.
  Future<void> dismiss() async {
    if (state) return;
    emit(true);
    await _prefs.setBool(_key, true);
  }
}
