// ABOUTME: Tests creator frequency changes during delayed and failed writes.
// ABOUTME: Protects against a double tap or closing a menu mid-save.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/for_you_creator/for_you_creator_cubit.dart';
import 'package:openvine/repositories/for_you_creator_preferences.dart';

class _Preferences extends Mock implements ForYouCreatorPreferences {}

void main() {
  group(ForYouCreatorCubit, () {
    final creator = 'b' * 64;
    late _Preferences preferences;
    setUp(() {
      preferences = _Preferences();
      when(() => preferences.contains(creator)).thenReturn(false);
    });

    test('keeps the previous choice when a save fails', () async {
      when(() => preferences.setReduced(creator, reduced: true))
          .thenAnswer((_) async => false);
      final cubit = ForYouCreatorCubit(preferences, creator);
      addTearDown(cubit.close);
      await cubit.toggle();
      expect(cubit.state, (reduced: false, saving: false, failed: true));
    });

    test('ignores duplicate taps and handles completion after close', () async {
      final pending = Completer<bool>();
      when(() => preferences.setReduced(creator, reduced: true))
          .thenAnswer((_) => pending.future);
      final cubit = ForYouCreatorCubit(preferences, creator);
      final saving = cubit.toggle();
      expect(cubit.state.saving, isTrue);
      await cubit.toggle();
      verify(() => preferences.setReduced(creator, reduced: true)).called(1);
      await cubit.close();
      pending.complete(true);
      await expectLater(saving, completes);
    });
  });
}
