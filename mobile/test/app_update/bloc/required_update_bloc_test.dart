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

    late _MockRequiredUpdateRepository repository;

    void known({required bool required}) =>
        when(() => repository.isUpdateRequired).thenReturn(required);

    void checkFinds(RequiredUpdateCheck check, {required bool required}) =>
        when(() => repository.check()).thenAnswer((_) async {
          known(required: required);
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
        'does nothing when the requirement was lifted meanwhile',
        build: build,
        act: (bloc) => bloc.add(const RequiredUpdateSafeMomentReached()),
        expect: () => const <RequiredUpdateState>[],
      );
    });
  });
}
