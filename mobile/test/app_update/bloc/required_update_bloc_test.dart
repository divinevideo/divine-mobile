import 'package:app_update_repository/app_update_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/app_update/app_update.dart';

class _MockRequiredUpdateRepository extends Mock
    implements RequiredUpdateRepository {}

void main() {
  group(RequiredUpdateBloc, () {
    const notRequired = RequiredUpdateState();
    const waiting = RequiredUpdateState(
      status: RequiredUpdateStatus.waitingForSafeMoment,
    );
    const blocking = RequiredUpdateState(status: RequiredUpdateStatus.blocking);
    const waitingWithoutUpdate = RequiredUpdateState(
      status: RequiredUpdateStatus.waitingForSafeMoment,
      hasUpdate: false,
    );
    const blockingWithoutUpdate = RequiredUpdateState(
      status: RequiredUpdateStatus.blocking,
      hasUpdate: false,
    );

    late _MockRequiredUpdateRepository repository;

    void known({required bool required, bool hasUpdate = true}) {
      when(() => repository.isUpdateRequired).thenReturn(required);
      when(() => repository.hasUpdate).thenReturn(hasUpdate);
    }

    void checkFinds(
      RequiredUpdateCheck check, {
      required bool required,
      bool hasUpdate = true,
    }) => when(() => repository.check()).thenAnswer((_) async {
      known(required: required, hasUpdate: hasUpdate);
      return check;
    });

    setUp(() {
      repository = _MockRequiredUpdateRepository();
      known(required: false);
    });

    RequiredUpdateBloc build() => RequiredUpdateBloc(repository: repository);

    group('initial state', () {
      test('lets the app run when no required update is known', () {
        final bloc = build();
        addTearDown(bloc.close);

        expect(bloc.state, equals(notRequired));
      });

      test('blocks at once when one is known from before', () {
        known(required: true);
        final bloc = build();
        addTearDown(bloc.close);

        expect(bloc.state, equals(blocking));
      });
    });

    group('RequiredUpdateCheckRequested', () {
      blocTest<RequiredUpdateBloc, RequiredUpdateState>(
        'still waits for a safe moment when there is no update to install',
        setUp: () => checkFinds(
          RequiredUpdateCheck.required,
          required: true,
          hasUpdate: false,
        ),
        build: build,
        act: (bloc) => bloc.add(const RequiredUpdateCheckRequested()),
        expect: () => [waitingWithoutUpdate],
      );

      blocTest<RequiredUpdateBloc, RequiredUpdateState>(
        'offers the update once the store has it',
        setUp: () {
          known(required: true, hasUpdate: false);
          checkFinds(RequiredUpdateCheck.required, required: true);
        },
        build: build,
        act: (bloc) => bloc.add(const RequiredUpdateCheckRequested()),
        expect: () => [blocking],
      );

      blocTest<RequiredUpdateBloc, RequiredUpdateState>(
        'waits for a safe moment when an update turns out to be required',
        setUp: () => checkFinds(RequiredUpdateCheck.required, required: true),
        build: build,
        act: (bloc) => bloc.add(const RequiredUpdateCheckRequested()),
        expect: () => [waiting],
      );

      blocTest<RequiredUpdateBloc, RequiredUpdateState>(
        'keeps blocking when a check fails and the update stays known',
        setUp: () {
          known(required: true);
          checkFinds(RequiredUpdateCheck.failed, required: true);
        },
        build: build,
        act: (bloc) => bloc.add(const RequiredUpdateCheckRequested()),
        expect: () => const <RequiredUpdateState>[],
        verify: (bloc) => expect(bloc.state, equals(blocking)),
      );

      blocTest<RequiredUpdateBloc, RequiredUpdateState>(
        'gives the app back once the requirement is lifted',
        setUp: () {
          known(required: true);
          checkFinds(RequiredUpdateCheck.notRequired, required: false);
        },
        build: build,
        act: (bloc) => bloc.add(const RequiredUpdateCheckRequested()),
        expect: () => [notRequired],
      );

      blocTest<RequiredUpdateBloc, RequiredUpdateState>(
        'gives the app back when what was known expires without an answer',
        setUp: () {
          known(required: true);
          checkFinds(RequiredUpdateCheck.skipped, required: false);
        },
        build: build,
        act: (bloc) => bloc.add(const RequiredUpdateCheckRequested()),
        expect: () => [notRequired],
      );
    });

    group('RequiredUpdateSafeMomentReached', () {
      blocTest<RequiredUpdateBloc, RequiredUpdateState>(
        'blocks when an update was waiting',
        build: build,
        seed: () => waiting,
        act: (bloc) => bloc.add(const RequiredUpdateSafeMomentReached()),
        expect: () => [blocking],
      );

      blocTest<RequiredUpdateBloc, RequiredUpdateState>(
        'keeps saying that there is no update',
        build: build,
        seed: () => waitingWithoutUpdate,
        act: (bloc) => bloc.add(const RequiredUpdateSafeMomentReached()),
        expect: () => [blockingWithoutUpdate],
      );

      blocTest<RequiredUpdateBloc, RequiredUpdateState>(
        'does nothing when the requirement was lifted meanwhile',
        build: build,
        act: (bloc) => bloc.add(const RequiredUpdateSafeMomentReached()),
        expect: () => const <RequiredUpdateState>[],
      );
    });
  });
}
