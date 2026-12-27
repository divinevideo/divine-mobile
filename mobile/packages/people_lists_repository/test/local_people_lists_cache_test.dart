// ABOUTME: Tests for LocalPeopleListsCache Hive-backed people-list storage.
// ABOUTME: Covers owner scoping, sort order, tombstones, and recreation.

// `DateTime.utc(year, month, 1)` passes an explicit day-of-month to document
// the test date even though `1` matches the default; readability wins here.
// ignore_for_file: avoid_redundant_argument_values

import 'dart:async';
import 'dart:io';

import 'package:hive_ce/hive_ce.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:people_lists_repository/src/local_people_lists_cache.dart';
import 'package:test/test.dart';

import 'helpers/hive_test_home.dart';

class _MockBox extends Mock implements Box<dynamic> {}

/// Test constants. Full pubkeys — never truncate.
const _ownerA =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _ownerB =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const _memberA =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
const _memberB =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';

UserList _list({
  required String id,
  required DateTime updatedAt,
  String name = 'Crew',
  List<String> pubkeys = const [_memberA],
}) {
  return UserList(
    id: id,
    name: name,
    pubkeys: pubkeys,
    createdAt: updatedAt,
    updatedAt: updatedAt,
  );
}

void main() {
  group(LocalPeopleListsCache, () {
    late Directory tempDir;
    late int boxCounter;

    Future<Box<dynamic>> Function() makeOpener() {
      final boxName = 'people_lists_test_${boxCounter++}';
      return () async => Hive.openBox<dynamic>(boxName, path: tempDir.path);
    }

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp(
        'local_people_lists_cache_test_',
      );
      setHiveTestHome(tempDir.path);
      boxCounter = 0;
    });

    tearDown(() async {
      await Hive.close();
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    group('readLists', () {
      test('returns empty list when no entries exist', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());

        final lists = await cache.readLists(ownerPubkey: _ownerA);

        expect(lists, isEmpty);
      });

      test('scopes entries by owner pubkey', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());
        final receivedAt = DateTime.utc(2026, 4, 20);

        await cache.putList(
          ownerPubkey: _ownerA,
          list: _list(id: 'owner-a-list', updatedAt: DateTime.utc(2026, 4, 1)),
          receivedAt: receivedAt,
        );
        await cache.putList(
          ownerPubkey: _ownerB,
          list: _list(id: 'owner-b-list', updatedAt: DateTime.utc(2026, 4, 2)),
          receivedAt: receivedAt,
        );

        final ownerALists = await cache.readLists(ownerPubkey: _ownerA);
        final ownerBLists = await cache.readLists(ownerPubkey: _ownerB);

        expect(ownerALists.map((l) => l.id), equals(['owner-a-list']));
        expect(ownerBLists.map((l) => l.id), equals(['owner-b-list']));
      });

      test('sorts lists by updatedAt descending', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());
        final receivedAt = DateTime.utc(2026, 4, 20);

        await cache.putList(
          ownerPubkey: _ownerA,
          list: _list(id: 'oldest', updatedAt: DateTime.utc(2026, 1, 1)),
          receivedAt: receivedAt,
        );
        await cache.putList(
          ownerPubkey: _ownerA,
          list: _list(id: 'newest', updatedAt: DateTime.utc(2026, 4, 1)),
          receivedAt: receivedAt,
        );
        await cache.putList(
          ownerPubkey: _ownerA,
          list: _list(id: 'middle', updatedAt: DateTime.utc(2026, 2, 1)),
          receivedAt: receivedAt,
        );

        final lists = await cache.readLists(ownerPubkey: _ownerA);

        expect(lists.map((l) => l.id), equals(['newest', 'middle', 'oldest']));
      });

      test('hides tombstoned listIds', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());
        final updatedAt = DateTime.utc(2026, 4, 1);

        await cache.putList(
          ownerPubkey: _ownerA,
          list: _list(id: 'keep-me', updatedAt: updatedAt),
          receivedAt: DateTime.utc(2026, 4, 5),
        );
        await cache.putList(
          ownerPubkey: _ownerA,
          list: _list(id: 'delete-me', updatedAt: updatedAt),
          receivedAt: DateTime.utc(2026, 4, 5),
        );

        await cache.markDeleted(
          ownerPubkey: _ownerA,
          listId: 'delete-me',
          deletedAt: DateTime.utc(2026, 4, 10),
        );

        final lists = await cache.readLists(ownerPubkey: _ownerA);

        expect(lists.map((l) => l.id), equals(['keep-me']));
      });

      test(
        'skips malformed rows and returns the remaining good rows',
        () async {
          // Share a single Hive box between the cache and the raw writer so
          // we can inject a malformed row behind the cache's back.
          const boxName = 'people_lists_test_shared';
          Future<Box<dynamic>> openShared() =>
              Hive.openBox<dynamic>(boxName, path: tempDir.path);

          final cache = LocalPeopleListsCache(openBox: openShared);
          final box = await openShared();

          await cache.putList(
            ownerPubkey: _ownerA,
            list: _list(id: 'good', updatedAt: DateTime.utc(2026, 4, 1)),
            receivedAt: DateTime.utc(2026, 4, 1),
          );

          // Malformed record: `list` payload is missing required fields so
          // `UserList.fromJson` will throw when the cache tries to decode it.
          await box.put('list:$_ownerA:broken', <String, dynamic>{
            'ownerPubkey': _ownerA,
            'list': <String, dynamic>{'nope': 'no required fields'},
            'receivedAtMillis': 0,
          });

          final lists = await cache.readLists(ownerPubkey: _ownerA);

          expect(lists.map((l) => l.id), equals(['good']));
        },
      );
    });

    group('putList', () {
      test('round-trips the complete publish source', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());
        final list = _list(
          id: 'source-list',
          updatedAt: DateTime.utc(2026, 4, 1),
        );
        const sourceTags = [
          ['d', 'source-list'],
          ['alt', 'Written elsewhere'],
          ['p', _memberA, 'wss://relay.example'],
        ];

        await cache.putList(
          ownerPubkey: _ownerA,
          list: list,
          receivedAt: DateTime.utc(2026, 4, 20),
          sourceTags: sourceTags,
          sourceContent: 'encrypted-private-items',
        );

        final record = await cache.readRecord(
          ownerPubkey: _ownerA,
          listId: list.id,
        );
        expect(record, isNotNull);
        expect(record!.list, list);
        expect(record.sourceTags, sourceTags);
        expect(record.sourceContent, 'encrypted-private-items');
        expect(record.hasPublishSource, isTrue);
      });

      test(
        'loads a legacy row without treating it as a publish source',
        () async {
          final cache = LocalPeopleListsCache(openBox: makeOpener());
          final list = _list(
            id: 'legacy-list',
            updatedAt: DateTime.utc(2026, 4, 1),
          );

          await cache.putList(
            ownerPubkey: _ownerA,
            list: list,
            receivedAt: DateTime.utc(2026, 4, 20),
          );

          final record = await cache.readRecord(
            ownerPubkey: _ownerA,
            listId: list.id,
          );
          expect(record, isNotNull);
          expect(record!.list, list);
          expect(record.hasPublishSource, isFalse);
        },
      );

      test('keeps a list readable but rejects its malformed source', () async {
        final box = await Hive.openBox<dynamic>(
          'malformed_source_${boxCounter++}',
          path: tempDir.path,
        );
        final list = _list(
          id: 'malformed-source',
          updatedAt: DateTime.utc(2026, 4, 1),
        );
        await box.put('list:$_ownerA:${list.id}', <String, dynamic>{
          'ownerPubkey': _ownerA,
          'list': list.toJson(),
          'receivedAtMillis': DateTime.utc(2026, 4, 20).millisecondsSinceEpoch,
          'sourceTags': [
            ['d', null],
          ],
          'sourceContent': '',
        });
        final cache = LocalPeopleListsCache(openBox: () async => box);

        expect(await cache.readLists(ownerPubkey: _ownerA), [list]);
        final record = await cache.readRecord(
          ownerPubkey: _ownerA,
          listId: list.id,
        );
        expect(record, isNotNull);
        expect(record!.list, list);
        expect(record.hasPublishSource, isFalse);
      });

      test('ignores events older than a tombstone', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());

        await cache.markDeleted(
          ownerPubkey: _ownerA,
          listId: 'ghost',
          deletedAt: DateTime.utc(2026, 4, 10),
        );

        // An older event arrives (e.g. lagging relay).
        await cache.putList(
          ownerPubkey: _ownerA,
          list: _list(id: 'ghost', updatedAt: DateTime.utc(2026, 4, 1)),
          receivedAt: DateTime.utc(2026, 4, 11),
        );

        final lists = await cache.readLists(ownerPubkey: _ownerA);

        expect(lists, isEmpty);
      });

      test('recreates a list when newer than its tombstone', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());

        await cache.markDeleted(
          ownerPubkey: _ownerA,
          listId: 'phoenix',
          deletedAt: DateTime.utc(2026, 4, 10),
        );

        await cache.putList(
          ownerPubkey: _ownerA,
          list: _list(
            id: 'phoenix',
            name: 'Phoenix Rising',
            pubkeys: const [_memberA, _memberB],
            updatedAt: DateTime.utc(2026, 4, 15),
          ),
          receivedAt: DateTime.utc(2026, 4, 15),
        );

        final lists = await cache.readLists(ownerPubkey: _ownerA);

        expect(lists, hasLength(1));
        expect(lists.single.id, equals('phoenix'));
        expect(lists.single.name, equals('Phoenix Rising'));
        expect(lists.single.pubkeys, equals(const [_memberA, _memberB]));
      });
    });

    group('watchLists', () {
      test('forwards box opener failures as stream errors', () async {
        final error = StateError('Hive storage is not initialized');
        final cache = LocalPeopleListsCache(openBox: () async => throw error);

        await expectLater(
          cache.watchLists(ownerPubkey: _ownerA),
          emitsInOrder([emitsError(same(error)), emitsDone]),
        );
      });

      test('retries box opener after a failed open', () async {
        final error = StateError('Hive storage is not initialized');
        final boxName = 'people_lists_test_retry_${boxCounter++}';
        var attempts = 0;
        final cache = LocalPeopleListsCache(
          openBox: () async {
            attempts += 1;
            if (attempts == 1) {
              throw error;
            }
            return Hive.openBox<dynamic>(boxName, path: tempDir.path);
          },
        );

        await expectLater(
          cache.watchLists(ownerPubkey: _ownerA),
          emitsInOrder([emitsError(same(error)), emitsDone]),
        );

        final lists = await cache.readLists(ownerPubkey: _ownerA);

        expect(lists, isEmpty);
        expect(attempts, 2);
      });

      test('does not watch the box when canceled before it opens', () async {
        final opening = Completer<Box<dynamic>>();
        final changes = StreamController<BoxEvent>.broadcast();
        addTearDown(changes.close);
        final box = _MockBox();
        when(() => box.keys).thenReturn(const <dynamic>[]);
        when(box.watch).thenAnswer((_) => changes.stream);
        final cache = LocalPeopleListsCache(openBox: () => opening.future);

        final subscription = cache
            .watchLists(ownerPubkey: _ownerA)
            .listen((_) {});
        await pumpEventQueue();
        await subscription.cancel();
        opening.complete(box);
        await pumpEventQueue();

        expect(changes.hasListener, isFalse);
      });

      test('emits current lists immediately, then on updates', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());

        await cache.putList(
          ownerPubkey: _ownerA,
          list: _list(id: 'initial', updatedAt: DateTime.utc(2026, 4, 1)),
          receivedAt: DateTime.utc(2026, 4, 1),
        );

        final emissions = <List<UserList>>[];
        final subscription = cache
            .watchLists(ownerPubkey: _ownerA)
            .listen(emissions.add);

        await pumpEventQueue();
        expect(emissions, hasLength(1));
        expect(emissions.first.map((l) => l.id), equals(['initial']));

        await cache.putList(
          ownerPubkey: _ownerA,
          list: _list(id: 'second', updatedAt: DateTime.utc(2026, 4, 5)),
          receivedAt: DateTime.utc(2026, 4, 5),
        );
        await pumpEventQueue();

        expect(emissions.last.map((l) => l.id), equals(['second', 'initial']));

        await subscription.cancel();
      });

      test('does not emit for a different owner', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());

        // Warm the cache so the watch stream's first emission arrives
        // synchronously once we subscribe.
        await cache.readLists(ownerPubkey: _ownerA);

        final emissionsForA = <List<UserList>>[];
        final subscription = cache
            .watchLists(ownerPubkey: _ownerA)
            .listen(emissionsForA.add);
        await pumpEventQueue();
        expect(emissionsForA, hasLength(1));
        expect(emissionsForA.first, isEmpty);

        // Snapshot the exact emissions we had before touching the other owner.
        final before = List<List<UserList>>.from(emissionsForA);

        await cache.putList(
          ownerPubkey: _ownerB,
          list: _list(id: 'owner-b-only', updatedAt: DateTime.utc(2026, 4, 5)),
          receivedAt: DateTime.utc(2026, 4, 5),
        );
        await pumpEventQueue();

        // Writing under owner B must produce zero additional emissions for A.
        expect(emissionsForA, equals(before));

        await subscription.cancel();
      });

      test('emits after tombstone hides the list', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());

        await cache.putList(
          ownerPubkey: _ownerA,
          list: _list(id: 'temporary', updatedAt: DateTime.utc(2026, 4, 1)),
          receivedAt: DateTime.utc(2026, 4, 1),
        );

        final emissions = <List<UserList>>[];
        final subscription = cache
            .watchLists(ownerPubkey: _ownerA)
            .listen(emissions.add);
        await pumpEventQueue();

        await cache.markDeleted(
          ownerPubkey: _ownerA,
          listId: 'temporary',
          deletedAt: DateTime.utc(2026, 4, 2),
        );
        await pumpEventQueue();

        expect(emissions.last, isEmpty);

        await subscription.cancel();
      });
    });

    group('sweepOwners', () {
      test('keeps deleted revisions hidden for remembered accounts and '
          'leaves followed copies alone', () async {
        final open = makeOpener();
        final cache = LocalPeopleListsCache(openBox: open);
        final stamp = DateTime.utc(2020);
        final stale = _list(id: 'gone:old', updatedAt: stamp);
        for (final owner in [_ownerA, _ownerB]) {
          await cache.markDeleted(
            ownerPubkey: owner,
            listId: stale.id,
            deletedAt: stamp,
          );
        }
        await cache.putFollowedCopy(
          viewerPubkey: _ownerA,
          ownerPubkey: _ownerB,
          list: stale,
        );
        final box = await open();
        await box.put('deleted:malformed', 'unknown');
        expect(await cache.sweepOwners(() => null), 0);
        expect(box.length, 4);
        expect(await cache.sweepOwners(() => {_ownerA.toUpperCase()}), 1);
        expect(await cache.sweepOwners(() => {_ownerA}), 0);
        expect(box.get('deleted:malformed'), 'unknown');
        expect(
          await cache.readFollowedCopies(viewerPubkey: _ownerA),
          hasLength(1),
        );

        await cache.putList(
          ownerPubkey: _ownerA,
          list: stale,
          receivedAt: DateTime.utc(2026),
        );
        expect(await cache.readLists(ownerPubkey: _ownerA), isEmpty);
        expect(await cache.sweepOwners(() => {}), 1);
      });

      test('reads the account registry after the box opens', () async {
        final box = await makeOpener()();
        final opening = Completer<Box<dynamic>>();
        final cache = LocalPeopleListsCache(openBox: () => opening.future);
        final keep = <String>{};
        final sweep = cache.sweepOwners(() => {...keep});
        keep.add(_ownerB);
        await box.put('deleted:$_ownerB:new', {'deletedAtMillis': 42});
        opening.complete(box);

        expect(await sweep, 0);
        expect(box.containsKey('deleted:$_ownerB:new'), isTrue);
      });
    });

    group('clearOwner', () {
      test('removes lists and tombstones for only that owner', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());
        final receivedAt = DateTime.utc(2026, 4, 1);

        await cache.putList(
          ownerPubkey: _ownerA,
          list: _list(id: 'a-list', updatedAt: receivedAt),
          receivedAt: receivedAt,
        );
        await cache.markDeleted(
          ownerPubkey: _ownerA,
          listId: 'a-ghost',
          deletedAt: receivedAt,
        );
        await cache.putList(
          ownerPubkey: _ownerB,
          list: _list(id: 'b-list', updatedAt: receivedAt),
          receivedAt: receivedAt,
        );

        await cache.clearOwner(ownerPubkey: _ownerA);

        expect(await cache.readLists(ownerPubkey: _ownerA), isEmpty);
        // Tombstone must be cleared: older events may now repopulate the list.
        await cache.putList(
          ownerPubkey: _ownerA,
          list: _list(id: 'a-ghost', updatedAt: receivedAt),
          receivedAt: receivedAt,
        );
        expect(
          (await cache.readLists(ownerPubkey: _ownerA)).map((l) => l.id),
          equals(['a-ghost']),
        );

        final ownerBLists = await cache.readLists(ownerPubkey: _ownerB);
        expect(ownerBLists.map((l) => l.id), equals(['b-list']));
      });
    });

    group('putLists', () {
      test('writes multiple lists in a single call', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());
        final receivedAt = DateTime.utc(2026, 4, 20);

        await cache.putLists(
          ownerPubkey: _ownerA,
          lists: [
            _list(id: 'one', updatedAt: DateTime.utc(2026, 4, 1)),
            _list(id: 'two', updatedAt: DateTime.utc(2026, 4, 5)),
          ],
          receivedAt: receivedAt,
        );

        final lists = await cache.readLists(ownerPubkey: _ownerA);

        expect(lists.map((l) => l.id), equals(['two', 'one']));
      });
    });

    group('followed copies', () {
      for (final id in [
        '界' * 50,
        'x' * 200,
        '${'x' * 200}a',
        '${'x' * 200}b',
      ]) {
        test(
          'long followed copy survives reopen: ${id.runes.length}',
          () async {
            final boxName = 'long_followed_${boxCounter++}';
            Future<Box<dynamic>> opener() =>
                Hive.openBox<dynamic>(boxName, path: tempDir.path);
            final cache = LocalPeopleListsCache(openBox: opener);
            await cache.putFollowedCopy(
              viewerPubkey: _ownerA,
              ownerPubkey: _ownerB,
              list: _list(id: id, updatedAt: DateTime.utc(2026)),
            );
            await (await opener()).close();
            final reopened = LocalPeopleListsCache(openBox: opener);
            expect(
              (await reopened.readFollowedCopies(
                viewerPubkey: _ownerA,
              )).single.list.id,
              id,
            );
            await reopened.removeFollowedCopy(
              viewerPubkey: _ownerA,
              ownerPubkey: _ownerB,
              listId: id,
            );
            expect(
              await reopened.readFollowedCopies(viewerPubkey: _ownerA),
              isEmpty,
            );
          },
        );
      }

      test('reads a copy back with its owner', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());

        await cache.putFollowedCopy(
          viewerPubkey: _ownerA,
          ownerPubkey: _ownerB,
          list: _list(id: 'crew', updatedAt: DateTime.utc(2026, 4, 1)),
        );

        final copies = await cache.readFollowedCopies(viewerPubkey: _ownerA);

        expect(copies, hasLength(1));
        expect(copies.single.ownerPubkey, equals(_ownerB));
        expect(copies.single.list.id, equals('crew'));
        expect(copies.single.list.pubkeys, equals([_memberA]));
      });

      test('keeps copies apart per viewer', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());
        await cache.putFollowedCopy(
          viewerPubkey: _ownerA,
          ownerPubkey: _memberA,
          list: _list(id: 'mine', updatedAt: DateTime.utc(2026, 4, 1)),
        );
        await cache.putFollowedCopy(
          viewerPubkey: _ownerB,
          ownerPubkey: _memberA,
          list: _list(id: 'theirs', updatedAt: DateTime.utc(2026, 4, 1)),
        );

        final forA = await cache.readFollowedCopies(viewerPubkey: _ownerA);
        final forB = await cache.readFollowedCopies(viewerPubkey: _ownerB);

        expect(forA.map((f) => f.list.id), equals(['mine']));
        expect(forB.map((f) => f.list.id), equals(['theirs']));
      });

      test('does not surface a copy among its owner lists', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());

        await cache.putFollowedCopy(
          viewerPubkey: _ownerA,
          ownerPubkey: _ownerB,
          list: _list(id: 'crew', updatedAt: DateTime.utc(2026, 4, 1)),
        );

        expect(await cache.readLists(ownerPubkey: _ownerA), isEmpty);
        expect(await cache.readLists(ownerPubkey: _ownerB), isEmpty);
      });

      test('orders copies by coordinate', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());
        for (final id in ['zebra', 'apple']) {
          await cache.putFollowedCopy(
            viewerPubkey: _ownerA,
            ownerPubkey: _ownerB,
            list: _list(id: id, updatedAt: DateTime.utc(2026, 1, 1)),
          );
        }

        final copies = await cache.readFollowedCopies(viewerPubkey: _ownerA);

        expect(copies.map((f) => f.list.id), equals(['apple', 'zebra']));
      });

      test(
        'putting a copy again replaces it, even with an older one',
        () async {
          final cache = LocalPeopleListsCache(openBox: makeOpener());
          await cache.putFollowedCopy(
            viewerPubkey: _ownerA,
            ownerPubkey: _ownerB,
            list: _list(id: 'crew', updatedAt: DateTime.utc(2026, 2, 1)),
          );

          await cache.putFollowedCopy(
            viewerPubkey: _ownerA,
            ownerPubkey: _ownerB,
            list: _list(
              id: 'crew',
              name: 'On screen',
              updatedAt: DateTime.utc(2026, 1, 1),
            ),
          );

          final copies = await cache.readFollowedCopies(viewerPubkey: _ownerA);
          expect(copies.single.list.name, equals('On screen'));
        },
      );

      test('removes a copy and leaves the others', () async {
        final cache = LocalPeopleListsCache(openBox: makeOpener());
        for (final id in ['keep', 'drop']) {
          await cache.putFollowedCopy(
            viewerPubkey: _ownerA,
            ownerPubkey: _ownerB,
            list: _list(id: id, updatedAt: DateTime.utc(2026, 1, 1)),
          );
        }

        await cache.removeFollowedCopy(
          viewerPubkey: _ownerA,
          ownerPubkey: _ownerB,
          listId: 'drop',
        );

        final copies = await cache.readFollowedCopies(viewerPubkey: _ownerA);
        expect(copies.map((f) => f.list.id), equals(['keep']));
      });

      test('skips a row that does not decode', () async {
        final opener = makeOpener();
        final cache = LocalPeopleListsCache(openBox: opener);
        await cache.putFollowedCopy(
          viewerPubkey: _ownerA,
          ownerPubkey: _ownerB,
          list: _list(id: 'good', updatedAt: DateTime.utc(2026, 1, 1)),
        );
        final box = await opener();
        await box.put('followed:$_ownerA:$_ownerB:no-owner', <String, dynamic>{
          'list': _list(
            id: 'no-owner',
            updatedAt: DateTime.utc(2026, 1, 1),
          ).toJson(),
        });
        await box.put('followed:$_ownerA:$_ownerB:no-list', <String, dynamic>{
          'ownerPubkey': _ownerB,
          'list': 'not a map',
        });
        await box.put('followed:$_ownerA:$_ownerB:not-a-map', 'garbage');

        final copies = await cache.readFollowedCopies(viewerPubkey: _ownerA);

        expect(copies.map((f) => f.list.id), equals(['good']));
      });

      group('refreshFollowedCopy', () {
        for (final incomingWins in [true, false]) {
          test(
            'equal timestamp ${incomingWins ? 'takes' : 'keeps'} '
            'the lower event id',
            () async {
              final cache = LocalPeopleListsCache(openBox: makeOpener());
              final higher = 'f' * 64;
              final lower = '0' * 64;
              final stamp = DateTime.utc(2026);
              final original = _list(
                id: 'crew',
                updatedAt: stamp,
              ).copyWith(nostrEventId: incomingWins ? higher : lower);
              final incoming = _list(
                id: 'crew',
                updatedAt: stamp,
                pubkeys: const [_memberB],
              ).copyWith(nostrEventId: incomingWins ? lower : higher);
              await cache.putFollowedCopy(
                viewerPubkey: _ownerA,
                ownerPubkey: _ownerB,
                list: original,
              );

              await cache.refreshFollowedCopy(
                viewerPubkey: _ownerA,
                ownerPubkey: _ownerB,
                list: incoming,
              );

              final stored = (await cache.readFollowedCopies(
                viewerPubkey: _ownerA,
              )).single.list;
              expect(stored.nostrEventId, lower);
              expect(stored.pubkeys, incomingWins ? [_memberB] : [_memberA]);
            },
          );
        }

        test('takes a newer revision', () async {
          final cache = LocalPeopleListsCache(openBox: makeOpener());
          await cache.putFollowedCopy(
            viewerPubkey: _ownerA,
            ownerPubkey: _ownerB,
            list: _list(id: 'crew', updatedAt: DateTime.utc(2026, 1, 1)),
          );

          await cache.refreshFollowedCopy(
            viewerPubkey: _ownerA,
            ownerPubkey: _ownerB,
            list: _list(
              id: 'crew',
              updatedAt: DateTime.utc(2026, 2, 1),
              pubkeys: const [_memberA, _memberB],
            ),
          );

          final copies = await cache.readFollowedCopies(
            viewerPubkey: _ownerA,
          );
          expect(copies.single.list.pubkeys, equals([_memberA, _memberB]));
        });

        test(
          'stores a copy that is not held, as after a cache reset',
          () async {
            final cache = LocalPeopleListsCache(openBox: makeOpener());

            await cache.refreshFollowedCopy(
              viewerPubkey: _ownerA,
              ownerPubkey: _ownerB,
              list: _list(id: 'crew', updatedAt: DateTime.utc(2026, 2, 1)),
            );

            final copies = await cache.readFollowedCopies(
              viewerPubkey: _ownerA,
            );
            expect(copies.single.list.id, equals('crew'));
          },
        );

        test('skips a revision that is not newer, waking nobody', () async {
          final cache = LocalPeopleListsCache(openBox: makeOpener());
          await cache.putFollowedCopy(
            viewerPubkey: _ownerA,
            ownerPubkey: _ownerB,
            list: _list(id: 'crew', updatedAt: DateTime.utc(2026, 2, 1)),
          );
          final emissions = <int>[];
          final subscription = cache
              .watchFollowedCopies(viewerPubkey: _ownerA)
              .listen((copies) => emissions.add(copies.length));
          addTearDown(subscription.cancel);
          await pumpEventQueue();
          expect(emissions, hasLength(1));

          await cache.refreshFollowedCopy(
            viewerPubkey: _ownerA,
            ownerPubkey: _ownerB,
            list: _list(
              id: 'crew',
              name: 'Stale',
              updatedAt: DateTime.utc(2026, 2, 1),
            ),
          );
          await pumpEventQueue();

          final copies = await cache.readFollowedCopies(
            viewerPubkey: _ownerA,
          );
          expect(copies.single.list.name, equals('Crew'));
          expect(emissions, hasLength(1));

          // The positive control: a newer revision does wake the listener.
          await cache.refreshFollowedCopy(
            viewerPubkey: _ownerA,
            ownerPubkey: _ownerB,
            list: _list(
              id: 'crew',
              name: 'Fresh',
              updatedAt: DateTime.utc(2026, 3, 1),
            ),
          );
          await pumpEventQueue();
          expect(emissions, hasLength(2));
        });

        test('repairs a row whose copy no longer decodes', () async {
          final opener = makeOpener();
          final cache = LocalPeopleListsCache(openBox: opener);
          final box = await opener();
          await box.put('followed:$_ownerA:$_ownerB:crew', <String, dynamic>{
            'ownerPubkey': _ownerB,
            'list': 'not a map',
          });

          await cache.refreshFollowedCopy(
            viewerPubkey: _ownerA,
            ownerPubkey: _ownerB,
            list: _list(id: 'crew', updatedAt: DateTime.utc(2026, 2, 1)),
          );

          final copies = await cache.readFollowedCopies(
            viewerPubkey: _ownerA,
          );
          expect(copies.single.list.id, equals('crew'));
        });
      });

      group('watchFollowedCopies', () {
        test('emits the current copies, then each change', () async {
          final cache = LocalPeopleListsCache(openBox: makeOpener());
          await cache.putFollowedCopy(
            viewerPubkey: _ownerA,
            ownerPubkey: _ownerB,
            list: _list(id: 'first', updatedAt: DateTime.utc(2026, 1, 1)),
          );

          final emissions = <List<String>>[];
          final subscription = cache
              .watchFollowedCopies(viewerPubkey: _ownerA)
              .listen((lists) {
                emissions.add([for (final f in lists) f.list.id]);
              });
          addTearDown(subscription.cancel);
          await pumpEventQueue();

          await cache.putFollowedCopy(
            viewerPubkey: _ownerA,
            ownerPubkey: _ownerB,
            list: _list(id: 'second', updatedAt: DateTime.utc(2026, 1, 1)),
          );
          await pumpEventQueue();
          await cache.removeFollowedCopy(
            viewerPubkey: _ownerA,
            ownerPubkey: _ownerB,
            listId: 'first',
          );
          await pumpEventQueue();

          expect(
            emissions,
            equals([
              ['first'],
              ['first', 'second'],
              ['second'],
            ]),
          );
        });

        test("stays quiet for another viewer's copies and for the "
            'owner-scoped rows', () async {
          final cache = LocalPeopleListsCache(openBox: makeOpener());
          final emissions = <List<String>>[];
          final subscription = cache
              .watchFollowedCopies(viewerPubkey: _ownerA)
              .listen((lists) {
                emissions.add([for (final f in lists) f.list.id]);
              });
          addTearDown(subscription.cancel);
          await pumpEventQueue();

          await cache.putFollowedCopy(
            viewerPubkey: _ownerB,
            ownerPubkey: _memberA,
            list: _list(id: 'other', updatedAt: DateTime.utc(2026, 1, 1)),
          );
          await cache.putList(
            ownerPubkey: _ownerA,
            list: _list(id: 'own', updatedAt: DateTime.utc(2026, 1, 1)),
            receivedAt: DateTime.utc(2026, 5, 1),
          );
          await pumpEventQueue();

          expect(emissions, equals([<String>[]]));
        });

        test('reaches a listener holding another cache instance', () async {
          final opener = makeOpener();
          final listening = LocalPeopleListsCache(openBox: opener);
          final writing = LocalPeopleListsCache(openBox: opener);
          final emissions = <List<String>>[];
          final subscription = listening
              .watchFollowedCopies(viewerPubkey: _ownerA)
              .listen((lists) {
                emissions.add([for (final f in lists) f.list.id]);
              });
          addTearDown(subscription.cancel);
          await pumpEventQueue();

          await writing.putFollowedCopy(
            viewerPubkey: _ownerA,
            ownerPubkey: _ownerB,
            list: _list(id: 'crew', updatedAt: DateTime.utc(2026, 1, 1)),
          );
          await pumpEventQueue();

          expect(emissions.last, equals(['crew']));
        });

        test('ends without an error when a cache repair deletes the box '
            'under it', () async {
          final boxName = 'people_lists_test_repair_${boxCounter++}';
          Future<Box<dynamic>> opener() =>
              Hive.openBox<dynamic>(boxName, path: tempDir.path);
          final cache = LocalPeopleListsCache(openBox: opener);
          for (final id in ['first', 'second']) {
            await cache.putFollowedCopy(
              viewerPubkey: _ownerA,
              ownerPubkey: _ownerB,
              list: _list(id: id, updatedAt: DateTime.utc(2026, 1, 1)),
            );
          }
          final emissions = <List<String>>[];
          final errors = <Object>[];
          final done = Completer<void>();
          final subscription = cache
              .watchFollowedCopies(viewerPubkey: _ownerA)
              .listen(
                (lists) => emissions.add([for (final f in lists) f.list.id]),
                onError: errors.add,
                onDone: done.complete,
              );
          addTearDown(subscription.cancel);
          await pumpEventQueue();
          expect(emissions.single, equals(['first', 'second']));

          // The order CacheRecoveryService wipes the box in: clear() queues a
          // deletion event per row, and deleteBoxFromDisk closes the box
          // before they are delivered.
          final box = await opener();
          await box.clear();
          await Hive.deleteBoxFromDisk(boxName);
          await done.future;

          expect(errors, isEmpty);
          expect(emissions, hasLength(1));
        });
      });

      group('clearFollowedCopies', () {
        test("removes one viewer's copies and nothing else", () async {
          final cache = LocalPeopleListsCache(openBox: makeOpener());
          await cache.putFollowedCopy(
            viewerPubkey: _ownerA,
            ownerPubkey: _memberA,
            list: _list(id: 'leaving', updatedAt: DateTime.utc(2026, 1, 1)),
          );
          await cache.putFollowedCopy(
            viewerPubkey: _ownerB,
            ownerPubkey: _memberA,
            list: _list(id: 'staying', updatedAt: DateTime.utc(2026, 1, 1)),
          );
          await cache.putList(
            ownerPubkey: _ownerA,
            list: _list(id: 'own', updatedAt: DateTime.utc(2026, 1, 1)),
            receivedAt: DateTime.utc(2026, 5, 1),
          );

          await cache.clearFollowedCopies(viewerPubkey: _ownerA);

          expect(
            await cache.readFollowedCopies(viewerPubkey: _ownerA),
            isEmpty,
          );
          expect(
            (await cache.readFollowedCopies(
              viewerPubkey: _ownerB,
            )).map((f) => f.list.id),
            equals(['staying']),
          );
          expect(
            (await cache.readLists(ownerPubkey: _ownerA)).map((l) => l.id),
            equals(['own']),
          );
        });

        test('is a no-op for a viewer with no copies', () async {
          final cache = LocalPeopleListsCache(openBox: makeOpener());
          await cache.putFollowedCopy(
            viewerPubkey: _ownerB,
            ownerPubkey: _memberA,
            list: _list(id: 'staying', updatedAt: DateTime.utc(2026, 1, 1)),
          );

          await cache.clearFollowedCopies(viewerPubkey: _ownerA);

          expect(
            await cache.readFollowedCopies(viewerPubkey: _ownerB),
            hasLength(1),
          );
        });
      });
    });
  });
}
