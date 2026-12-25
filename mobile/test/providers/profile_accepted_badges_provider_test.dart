import 'package:badge_repository/badge_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/providers/repository_providers.dart';

import '../helpers/test_pubkeys.dart';

class _MockBadgeRepository extends Mock implements BadgeRepository {}

void main() {
  group('profileAcceptedBadgesProvider', () {
    final person = testPubkeyFromSeed(2);
    final shown = [
      ProfileBadgeViewData(
        badge: Nip58ProfileBadgeRef(
          definitionCoordinate: '30009:${testPubkeyFromSeed(3)}:daily',
          awardEventId: 'e' * 64,
        ),
      ),
    ];
    late _MockBadgeRepository repository;
    late ProviderContainer container;

    setUp(() {
      repository = _MockBadgeRepository();
      when(
        () => repository.watchAcceptedBadgesForProfile(
          person,
          showing: any(named: 'showing'),
        ),
      ).thenAnswer((_) => Stream.value(shown));
      container = ProviderContainer(
        overrides: [badgeRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
    });

    test('a first read starts from nothing shown', () async {
      final subscription = container.listen(
        profileAcceptedBadgesProvider(person),
        (_, _) {},
      );
      addTearDown(subscription.close);

      await container.read(profileAcceptedBadgesProvider(person).future);

      verify(
        () => repository.watchAcceptedBadgesForProfile(person),
      ).called(1);
    });

    test('a read started again starts from the badges shown', () async {
      final subscription = container.listen(
        profileAcceptedBadgesProvider(person),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await container.read(profileAcceptedBadgesProvider(person).future);

      container.invalidate(profileAcceptedBadgesProvider(person));
      await container.read(profileAcceptedBadgesProvider(person).future);

      verify(
        () => repository.watchAcceptedBadgesForProfile(person, showing: shown),
      ).called(1);
    });
  });
}
