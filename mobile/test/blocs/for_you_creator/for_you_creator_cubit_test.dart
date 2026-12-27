// ABOUTME: Tests creator frequency changes during delayed and failed writes.
// ABOUTME: Protects against a double tap or closing a menu mid-save.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/for_you_creator/for_you_creator_cubit.dart';
import 'package:openvine/repositories/for_you_creator_preferences.dart';

import '../../helpers/test_pubkeys.dart';

class _Preferences extends Mock implements ForYouCreatorPreferences {}

class _ErrorRecordingObserver extends BlocObserver {
  final errors = <Object>[];

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    errors.add(error);
    super.onError(bloc, error, stackTrace);
  }
}

void main() {
  group(ForYouCreatorCubit, () {
    final creator = testPubkeyFromSeed(1);
    late _Preferences preferences;
    setUp(() {
      preferences = _Preferences();
      when(() => preferences.contains(creator)).thenReturn(false);
    });

    for (final reduced in [false, true]) {
      blocTest<ForYouCreatorCubit, ForYouCreatorState>(
        'changes the choice "reduced: $reduced" once it is saved',
        setUp: () {
          when(() => preferences.contains(creator)).thenReturn(reduced);
          when(
            () => preferences.setReduced(creator, reduced: !reduced),
          ).thenAnswer((_) async {});
        },
        build: () => ForYouCreatorCubit(preferences, creator),
        act: (cubit) => cubit.toggle(),
        expect: () => [
          (reduced: reduced, saving: true, failed: false),
          (reduced: !reduced, saving: false, failed: false),
        ],
      );

      blocTest<ForYouCreatorCubit, ForYouCreatorState>(
        'keeps the choice "reduced: $reduced" and reports a failed save',
        setUp: () {
          when(() => preferences.contains(creator)).thenReturn(reduced);
          when(
            () => preferences.setReduced(creator, reduced: !reduced),
          ).thenThrow(const ForYouCreatorSaveException());
        },
        build: () => ForYouCreatorCubit(preferences, creator),
        act: (cubit) => cubit.toggle(),
        expect: () => [
          (reduced: reduced, saving: true, failed: false),
          (reduced: reduced, saving: false, failed: true),
        ],
        errors: () => [isA<ForYouCreatorSaveException>()],
      );
    }

    test('reports a save that fails after the menu closed', () async {
      final observer = _ErrorRecordingObserver();
      final previousObserver = Bloc.observer;
      Bloc.observer = observer;
      addTearDown(() => Bloc.observer = previousObserver);
      final pending = Completer<void>();
      when(
        () => preferences.setReduced(creator, reduced: true),
      ).thenAnswer((_) => pending.future);
      final cubit = ForYouCreatorCubit(preferences, creator);

      final saving = cubit.toggle();
      await cubit.close();
      pending.completeError(const ForYouCreatorSaveException());

      await expectLater(saving, completes);
      expect(observer.errors, [isA<ForYouCreatorSaveException>()]);
    });

    test('ignores duplicate taps and handles completion after close', () async {
      final pending = Completer<void>();
      when(
        () => preferences.setReduced(creator, reduced: true),
      ).thenAnswer((_) => pending.future);
      final cubit = ForYouCreatorCubit(preferences, creator);
      final saving = cubit.toggle();
      expect(cubit.state.saving, isTrue);
      await cubit.toggle();
      verify(() => preferences.setReduced(creator, reduced: true)).called(1);
      await cubit.close();
      pending.complete();
      await expectLater(saving, completes);
    });
  });
}
