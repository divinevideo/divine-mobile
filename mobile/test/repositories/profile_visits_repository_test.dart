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
          database: database,
          ownerPubkey: owner,
          now: () => now,
        );

    test('keeps the first playback across replays and restarts', () async {
      await repositoryFor(viewer).recordPlayback(person, 'publication');
      final later = ProfileVisitsRepository(
        database: database,
        ownerPubkey: viewer,
        now: () => now.add(const Duration(days: 1)),
      );
      await later.recordPlayback(person, 'publication');
      final watched = await later.playbacks([person]);
      expect(watched.single.watchedAt, now.millisecondsSinceEpoch);
    });

    test('ignores visits, the viewer and signed-out playback', () async {
      await database.profileVisitsDao.recordVisit(
        ownerPubkey: viewer,
        profilePubkey: person,
        visitedAt: now,
      );
      await repositoryFor(viewer).recordPlayback(viewer, 'self');
      await repositoryFor(null).recordPlayback(person, 'signed-out');
      expect(await repositoryFor(viewer).playbacks([person]), isEmpty);
      expect(await database.select(database.authorVideoWatches).get(), isEmpty);
    });

    test('isolates owners and drops their history when removed', () async {
      final other = testPubkeyFromSeed(3);
      await repositoryFor(viewer).recordPlayback(person, 'one');
      await repositoryFor(other).recordPlayback(person, 'two');
      expect(
        (await repositoryFor(other).playbacks([person])).single.videoKey,
        'two',
      );
      await database.profileVisitsDao.deleteForOwnersNotIn({viewer});
      expect(await repositoryFor(other).playbacks([person]), isEmpty);
      expect(
        (await repositoryFor(viewer).playbacks([person])).single.videoKey,
        'one',
      );
      await database.profileVisitsDao.deleteAllForOwner(viewer);
      expect(await database.select(database.authorVideoWatches).get(), isEmpty);
    });
  });
}
