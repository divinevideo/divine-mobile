// ABOUTME: Unit tests for ProfileVisitsDao: latest visit per person, account
// ABOUTME: isolation, and expiry.

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(ProfileVisitsDao, () {
    late AppDatabase database;
    late ProfileVisitsDao dao;

    final ownerA = 'a' * 64;
    final ownerB = 'd' * 64;
    final profile = 'e' * 64;
    final monday = DateTime(2026, 12, 7, 9, 30);
    final friday = DateTime(2026, 12, 11, 18);

    setUp(() {
      database = AppDatabase.test(NativeDatabase.memory());
      dao = database.profileVisitsDao;
    });

    tearDown(() => database.close());

    Future<void> visit(String owner, DateTime at) => dao.recordVisit(
      ownerPubkey: owner,
      profilePubkey: profile,
      visitedAt: at,
    );
    Future<DateTime?> lastVisit(String owner) =>
        dao.lastVisit(ownerPubkey: owner, profilePubkey: profile);

    test('a batch only returns the requested authors and owner', () async {
      for (final author in [ownerB, profile]) {
        await dao.recordPlayback(
          ownerPubkey: ownerA,
          authorPubkey: author,
          videoKey: 'video',
          at: monday,
        );
      }
      final both = await dao.playbacks(ownerA, [profile, ownerB]);
      expect(
        both.map((row) => row.authorPubkey),
        unorderedEquals([profile, ownerB]),
      );
      expect(await dao.playbacks(ownerB, [profile]), isEmpty);
      expect(
        (await dao.playbacks(ownerA, [profile])).single.authorPubkey,
        profile,
      );
      expect(await dao.deleteAllForOwner(ownerA), 2);
      expect(await dao.playbacks(ownerA, [profile, ownerB]), isEmpty);
    });

    group('recordVisit', () {
      test('remembers the latest visit', () async {
        expect(await lastVisit(ownerA), isNull);

        await visit(ownerA, monday);
        expect(await lastVisit(ownerA), monday);

        await visit(ownerA, friday);
        expect(await lastVisit(ownerA), friday);
      });

      test('never moves back in time', () async {
        await visit(ownerA, friday);
        await visit(ownerA, monday);

        expect(await lastVisit(ownerA), friday);
      });

      test('keeps accounts apart', () async {
        await visit(ownerA, monday);

        expect(await lastVisit(ownerB), isNull);
      });
    });

    test('deleteAllForOwner deletes only that account', () async {
      await visit(ownerA, monday);
      await visit(ownerB, friday);

      expect(await dao.deleteAllForOwner(ownerA), 1);

      expect(await lastVisit(ownerA), isNull);
      expect(await lastVisit(ownerB), friday);
    });

    test('deleteForOwnersNotIn keeps the named accounts', () async {
      await visit(ownerA, monday);
      await visit(ownerB, friday);

      expect(await dao.deleteForOwnersNotIn({ownerB}), 1);

      expect(await lastVisit(ownerA), isNull);
      expect(await lastVisit(ownerB), friday);
    });

    test('deleteExpired forgets visits older than a year', () async {
      await visit(ownerA, monday);
      await visit(ownerB, friday);

      final now = monday.add(
        ProfileVisitsDao.retention + const Duration(days: 1),
      );
      expect(await dao.deleteExpired(now), 1);

      expect(await lastVisit(ownerA), isNull);
      expect(await lastVisit(ownerB), friday);
    });

    test('startup cleanup forgets expired visits', () async {
      await visit(ownerA, DateTime(2020));
      await visit(ownerB, DateTime.now());

      await database.runStartupCleanup();

      expect(await lastVisit(ownerA), isNull);
      expect(await lastVisit(ownerB), isNotNull);
    });
  });
}
