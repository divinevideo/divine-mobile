// ABOUTME: Tests for DmTypingPreferenceCubit, the Settings typing indicators
// ABOUTME: switch: seeding, the write, a refused save and post-close safety.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/dm_typing_preference/dm_typing_preference_cubit.dart';
import 'package:openvine/blocs/dm_typing_preference/dm_typing_preference_state.dart';
import 'package:openvine/services/dm_typing_preference_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_pubkeys.dart';

class _MockPreferences extends Mock implements SharedPreferences {}

class _ListenerCountingService extends DmTypingPreferenceService {
  // The base class names its private field `_prefs`, so no super parameter can
  // share that name.
  // ignore: matching_super_parameters
  _ListenerCountingService(super.prefs, {required super.account});

  bool get hasListeningCubit => hasListeners;
}

void main() {
  group(DmTypingPreferenceCubit, () {
    final account = testPubkeyFromSeed(1);
    final storageKey = DmTypingPreferenceService.storageKey(account);

    late SharedPreferences prefs;
    late DmTypingPreferenceService service;

    Future<void> createService({required bool stored}) async {
      SharedPreferences.setMockInitialValues({
        if (stored) storageKey: true,
      });
      prefs = await SharedPreferences.getInstance();
      service = DmTypingPreferenceService(prefs, account: account);
      addTearDown(service.dispose);
    }

    group('initial state', () {
      test('is off for an account that never chose', () async {
        await createService(stored: false);
        final cubit = DmTypingPreferenceCubit(service: service);
        addTearDown(cubit.close);

        expect(
          cubit.state,
          const DmTypingPreferenceState(),
        );
      });

      test('seeds from the stored choice', () async {
        await createService(stored: true);
        final cubit = DmTypingPreferenceCubit(service: service);
        addTearDown(cubit.close);

        expect(cubit.state.sharesTyping, isTrue);
        expect(cubit.state.saveStatus, DmTypingPreferenceSaveStatus.idle);
      });
    });

    group('setSharesTyping', () {
      blocTest<DmTypingPreferenceCubit, DmTypingPreferenceState>(
        'turns the choice on and stores it for the account',
        setUp: () => createService(stored: false),
        build: () => DmTypingPreferenceCubit(service: service),
        act: (cubit) => cubit.setSharesTyping(true),
        expect: () => const [
          DmTypingPreferenceState(
            saveStatus: DmTypingPreferenceSaveStatus.saving,
          ),
          DmTypingPreferenceState(
            sharesTyping: true,
            saveStatus: DmTypingPreferenceSaveStatus.saving,
          ),
          DmTypingPreferenceState(sharesTyping: true),
        ],
        verify: (_) {
          expect(prefs.getBool(storageKey), isTrue);
          expect(service.sharesTyping, isTrue);
        },
      );

      blocTest<DmTypingPreferenceCubit, DmTypingPreferenceState>(
        'turns a stored choice off and stores that',
        setUp: () => createService(stored: true),
        build: () => DmTypingPreferenceCubit(service: service),
        act: (cubit) => cubit.setSharesTyping(false),
        expect: () => const [
          DmTypingPreferenceState(
            sharesTyping: true,
            saveStatus: DmTypingPreferenceSaveStatus.saving,
          ),
          DmTypingPreferenceState(
            saveStatus: DmTypingPreferenceSaveStatus.saving,
          ),
          DmTypingPreferenceState(),
        ],
        verify: (_) => expect(prefs.getBool(storageKey), isFalse),
      );
    });

    group('refused save', () {
      late _MockPreferences refusingPrefs;

      setUp(() {
        refusingPrefs = _MockPreferences();
        when(() => refusingPrefs.getBool(any())).thenReturn(null);
        service = DmTypingPreferenceService(refusingPrefs, account: account);
        addTearDown(service.dispose);
      });

      blocTest<DmTypingPreferenceCubit, DmTypingPreferenceState>(
        'rolls the choice back, reports a failure and keeps the error',
        setUp: () {
          when(
            () => refusingPrefs.setBool(any(), any()),
          ).thenAnswer((_) async => false);
        },
        build: () => DmTypingPreferenceCubit(service: service),
        act: (cubit) => cubit.setSharesTyping(true),
        expect: () => const [
          DmTypingPreferenceState(
            saveStatus: DmTypingPreferenceSaveStatus.saving,
          ),
          DmTypingPreferenceState(
            sharesTyping: true,
            saveStatus: DmTypingPreferenceSaveStatus.saving,
          ),
          DmTypingPreferenceState(
            saveStatus: DmTypingPreferenceSaveStatus.saving,
          ),
          DmTypingPreferenceState(
            saveStatus: DmTypingPreferenceSaveStatus.failure,
          ),
        ],
        errors: () => [isA<DmTypingPreferenceSaveException>()],
        verify: (_) => expect(service.sharesTyping, isFalse),
      );

      blocTest<DmTypingPreferenceCubit, DmTypingPreferenceState>(
        'treats a platform error like a refused save',
        setUp: () {
          when(
            () => refusingPrefs.setBool(any(), any()),
          ).thenThrow(PlatformException(code: 'disk-full'));
        },
        build: () => DmTypingPreferenceCubit(service: service),
        act: (cubit) => cubit.setSharesTyping(true),
        expect: () => const [
          DmTypingPreferenceState(
            saveStatus: DmTypingPreferenceSaveStatus.saving,
          ),
          DmTypingPreferenceState(
            sharesTyping: true,
            saveStatus: DmTypingPreferenceSaveStatus.saving,
          ),
          DmTypingPreferenceState(
            saveStatus: DmTypingPreferenceSaveStatus.saving,
          ),
          DmTypingPreferenceState(
            saveStatus: DmTypingPreferenceSaveStatus.failure,
          ),
        ],
        errors: () => [isA<PlatformException>()],
      );

      blocTest<DmTypingPreferenceCubit, DmTypingPreferenceState>(
        'clears the failure when the next save works',
        setUp: () {
          when(
            () => refusingPrefs.setBool(any(), any()),
          ).thenAnswer((_) async => false);
        },
        build: () => DmTypingPreferenceCubit(service: service),
        act: (cubit) async {
          await cubit.setSharesTyping(true);
          when(
            () => refusingPrefs.setBool(any(), any()),
          ).thenAnswer((_) async => true);
          await cubit.setSharesTyping(true);
        },
        skip: 4,
        expect: () => const [
          DmTypingPreferenceState(
            saveStatus: DmTypingPreferenceSaveStatus.saving,
          ),
          DmTypingPreferenceState(
            sharesTyping: true,
            saveStatus: DmTypingPreferenceSaveStatus.saving,
          ),
          DmTypingPreferenceState(sharesTyping: true),
        ],
        errors: () => [isA<DmTypingPreferenceSaveException>()],
      );
    });

    group('service changes', () {
      test('follows a choice made outside the cubit', () async {
        await createService(stored: false);
        final cubit = DmTypingPreferenceCubit(service: service);
        addTearDown(cubit.close);
        expect(cubit.state.sharesTyping, isFalse);

        await service.setSharesTyping(true);

        expect(cubit.state.sharesTyping, isTrue);
      });

      test('stops listening once closed', () async {
        await createService(stored: false);
        final observed = _ListenerCountingService(prefs, account: account);
        addTearDown(observed.dispose);
        final cubit = DmTypingPreferenceCubit(service: observed);
        expect(observed.hasListeningCubit, isTrue);

        await cubit.close();

        expect(observed.hasListeningCubit, isFalse);
      });

      test('can be closed while a save is in flight', () async {
        await createService(stored: false);
        final cubit = DmTypingPreferenceCubit(service: service);

        final saving = cubit.setSharesTyping(true);
        await cubit.close();
        await saving;

        expect(prefs.getBool(storageKey), isTrue);
      });
    });
  });
}
