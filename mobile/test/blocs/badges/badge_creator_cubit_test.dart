import 'package:badge_repository/badge_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/badges/badge_creator_cubit.dart';

class _MockBadgeRepository extends Mock implements BadgeRepository {}

void main() {
  group(BadgeCreatorCubit, () {
    late _MockBadgeRepository repository;

    setUp(() {
      repository = _MockBadgeRepository();
    });

    BadgeCreatorCubit buildCubit({required bool isKnown}) {
      when(() => repository.isKnownBadgeCreator).thenReturn(isKnown);
      return BadgeCreatorCubit(repository: repository);
    }

    test('starts from what the repository already knows', () {
      expect(buildCubit(isKnown: true).state, isTrue);
      expect(buildCubit(isKnown: false).state, isFalse);
    });

    group('load', () {
      blocTest<BadgeCreatorCubit, bool>(
        'turns true when the viewer has created a badge',
        setUp: () => when(
          () => repository.hasCreatedBadges(),
        ).thenAnswer((_) async => true),
        build: () => buildCubit(isKnown: false),
        act: (cubit) => cubit.load(),
        expect: () => [true],
      );

      blocTest<BadgeCreatorCubit, bool>(
        'turns false without reporting an error when nobody is signed in',
        setUp: () => when(
          () => repository.hasCreatedBadges(),
        ).thenThrow(const BadgeAccountUnavailableException()),
        build: () => buildCubit(isKnown: true),
        act: (cubit) => cubit.load(),
        expect: () => [false],
        errors: () => isEmpty,
      );

      blocTest<BadgeCreatorCubit, bool>(
        'keeps the known answer when the read fails',
        setUp: () => when(
          () => repository.hasCreatedBadges(),
        ).thenThrow(Exception('relay unreachable')),
        build: () => buildCubit(isKnown: true),
        act: (cubit) => cubit.load(),
        expect: () => isEmpty,
        errors: () => [isA<Exception>()],
        verify: (cubit) => expect(cubit.state, isTrue),
      );
    });
  });
}
