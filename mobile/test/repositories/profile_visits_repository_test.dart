import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/repositories/profile_visits_repository.dart';

import '../helpers/test_pubkeys.dart';

void main() {
  group(ProfileVisitsRepository, () {
    late AppDatabase database;
    final viewer = testPubkeyFromSeed(1);
    final person = testPubkeyFromSeed(2);
    final now = DateTime(2026, 12, 16, 12);

    setUp(() => database = AppDatabase.test(NativeDatabase.memory()));
    tearDown(() => database.close());

    ProfileVisitsRepository repositoryFor(String? owner) =>
        ProfileVisitsRepository(
          dao: database.profileVisitsDao,
          ownerPubkey: owner,
          now: () => now,
        );

    group('recordVisit', () {
      test('records now by default', () async {
        final repository = repositoryFor(viewer);
        expect(await repository.lastVisit(person), isNull);

        await repository.recordVisit(person);

        expect(await repository.lastVisit(person), now);
      });

      test('records an earlier moment when given one', () async {
        final earlier = now.subtract(const Duration(days: 2));
        final repository = repositoryFor(viewer);

        await repository.recordVisit(person, at: earlier);

        expect(await repository.lastVisit(person), earlier);
      });

      test("does not record the account's own profile", () async {
        final repository = repositoryFor(viewer);

        await repository.recordVisit(viewer);

        expect(await repository.lastVisit(viewer), isNull);
      });

      test('records nothing while signed out', () async {
        await repositoryFor(null).recordVisit(person);

        expect(await repositoryFor(null).lastVisit(person), isNull);
        expect(
          await database.select(database.profileVisits).get(),
          isEmpty,
        );
      });
    });
  });
}
