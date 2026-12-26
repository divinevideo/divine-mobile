// ABOUTME: Tests for DmSyncState — persistence of per-pubkey DM sync
// ABOUTME: boundaries (newestSyncedAt / oldestSyncedAt) in SharedPreferences.

import 'dart:convert';

import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

/// A preferences store that refuses every write, as a full disk does.
class _RefusingStore extends InMemorySharedPreferencesStore {
  _RefusingStore.withData(super.data) : super.withData();

  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      false;

  @override
  Future<bool> remove(String key) async => false;
}

void main() {
  group(DmSyncState, () {
    late SharedPreferences prefs;
    late DmSyncState state;

    const pkA = 'npub1aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    const pkB = 'npub1bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

    // Ascending plausible Nostr timestamps (Nov 2023). The boundary
    // assertions below only care about relative order, but `recordSeen`
    // floors anything before [DmSyncState.minPlausibleCreatedAt], so the
    // fixtures have to be times a real event could carry.
    const tsOldest = 1700000000;
    const tsMid = 1700000500;
    const tsNewer = 1700001000;
    const tsNewest = 1700002000;
    const tsOther = 1700003000;

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = await SharedPreferences.getInstance();
      state = DmSyncState(prefs);
    });

    group('read journal parsing', () {
      test('parses the journal once however often it is read', () async {
        await state.rememberReadCursors(pkA, {'tuple': 100});
        final stored = DmSyncState(await SharedPreferences.getInstance());

        final cursors = stored.readCursors(pkA);

        expect(cursors, {'tuple': 100});
        expect(stored.readCursors(pkA), same(cursors));
      });

      test('reads what another instance wrote since', () async {
        final other = DmSyncState(await SharedPreferences.getInstance());
        await state.rememberReadCursors(pkA, {'tuple': 100});
        expect(state.readCursors(pkA), {'tuple': 100});

        await other.rememberReadCursors(pkA, {'tuple': 200});

        expect(state.readCursors(pkA), {'tuple': 200});
      });

      test('keeps the conversation read last at the end', () async {
        await state.rememberReadCursors(pkA, {'first': 100, 'second': 200});

        await state.rememberReadCursors(pkA, {'first': 100});

        expect(state.readCursors(pkA).keys, ['second', 'first']);
      });

      test('puts the newest of the conversations read together last', () async {
        await state.rememberReadCursors(pkA, {
          'newest': 300,
          'middle': 200,
          'oldest': 100,
        });

        expect(state.readCursors(pkA).keys, ['oldest', 'middle', 'newest']);
      });
    });

    group('rememberReadCursors (repeated corruption)', () {
      test(
        'damaged history and repeat recovery preserve every source',
        () async {
          final key = DmSyncState.readStateStorageKey(pkA);
          await prefs.setString('${key}_quarantine', '{first');
          await prefs.setString(
            '${key}_quarantine_history',
            '{damaged-archive',
          );
          for (var i = 0; i < 2; i++) {
            await prefs.setString(key, '{second');
            await state.rememberReadCursors(pkA, {'tuple': 200});
          }
          expect(prefs.getString('${key}_quarantine'), '{first');
          expect(jsonDecode(prefs.getString('${key}_quarantine_history')!), [
            '{damaged-archive',
            '{second',
          ]);
          expect(state.readCursors(pkA), {'tuple': 200});
        },
      );

      test(
        'refused history leaves the current and prior source intact',
        () async {
          final key = DmSyncState.readStateStorageKey(pkA);
          await prefs.setString(key, '{second');
          await prefs.setString('${key}_quarantine', '{first');
          final original = SharedPreferencesStorePlatform.instance;
          addTearDown(() => SharedPreferencesStorePlatform.instance = original);
          SharedPreferencesStorePlatform.instance = _RefusingStore.withData({});
          await expectLater(
            state.rememberReadCursors(pkA, {'tuple': 200}),
            throwsStateError,
          );
          expect(prefs.getString(key), '{second');
          expect(prefs.getString('${key}_quarantine'), '{first');
          expect(prefs.getString('${key}_quarantine_history'), isNull);
        },
      );

      test(
        'preserves earlier quarantine and recovers the second source',
        () async {
          final key = DmSyncState.readStateStorageKey(pkA);
          await prefs.setString(key, '{first');
          await state.rememberReadCursors(pkA, {'tuple': 100});
          await prefs.setString(key, '{second');
          await state.rememberReadCursors(pkA, {'tuple': 200});
          expect(state.readCursors(pkA), {'tuple': 200});
          expect(prefs.getString('${key}_quarantine'), '{first');
          expect(prefs.getString('${key}_quarantine_history'), '["{second"]');
          expect(
            DmSyncState.readStateStorageKeys(pkA),
            contains('${key}_quarantine_history'),
          );
        },
      );
    });

    for (final corrupt in [
      '{',
      '{"revision":"bad","pending":true,"cursors":[]}',
    ]) {
      test(
        'corrupt read intent is preserved before recovery: $corrupt',
        () async {
          final key = DmSyncState.readStateStorageKey(pkA);
          await prefs.setString(key, corrupt);
          expect(state.readCursors(pkA), isEmpty);
          expect(state.pendingReadRevision(pkA), 0);
          expect(prefs.getString(key), corrupt);
          await state.rememberReadCursors(pkA, {'tuple': 100});
          expect(state.readCursors(pkA), {'tuple': 100});
          expect(prefs.getString('${key}_quarantine'), corrupt);
        },
      );
    }

    test(
      'boundary IDs survive restart and only merge at their own cursor',
      () async {
        await state.rememberReadCursors(
          pkA,
          {'tuple': 100},
          boundaryMessageIds: {
            'tuple': {'known'},
          },
        );
        await state.rememberReadCursors(
          pkA,
          {'tuple': 50},
          boundaryMessageIds: {
            'tuple': {'older'},
          },
        );
        expect(DmSyncState(prefs).readBoundaryMessageIds(pkA, 'tuple'), {
          'known',
        });
        await state.rememberReadCursors(
          pkA,
          {'tuple': 100},
          boundaryMessageIds: {
            'tuple': {'new'},
          },
        );
        expect(state.readBoundaryMessageIds(pkA, 'tuple'), {'known', 'new'});
        await state.rememberReadCursors(
          pkA,
          {'tuple': 200},
          boundaryMessageIds: {
            'tuple': {'latest'},
          },
        );
        expect(state.readBoundaryMessageIds(pkA, 'tuple'), {'latest'});
        expect(state.readCursors(pkA)['tuple'], 200);
      },
    );

    test(
      'read journal survives cache cleanup and stale acknowledgments',
      () async {
        await state.rememberReadCursors(pkA, {'tuple': 100});
        final first = state.pendingReadRevision(pkA);
        await state.rememberReadCursors(pkA, {'tuple': 50, 'other': 200});
        await state.acknowledgeReadRevision(pkA, first);
        expect(state.pendingReadRevision(pkA), greaterThan(first));
        await state.clear(pkA);
        await state.clearAll();
        expect(state.readCursors(pkA), {'tuple': 100, 'other': 200});
        final revision = state.pendingReadRevision(pkA);
        await state.acknowledgeReadRevision(pkA, revision);
        expect(state.pendingReadRevision(pkA), 0);
        expect(state.readCursors(pkA), {'tuple': 100, 'other': 200});
        expect(state.readCursors(pkB), isEmpty);
        expect(
          DmSyncState.readStateStorageKeys(pkA),
          contains(DmSyncState.readStateStorageKey(pkA)),
        );
      },
    );

    test('refused read intent restores the preferences cache', () async {
      final original = SharedPreferencesStorePlatform.instance;
      addTearDown(() => SharedPreferencesStorePlatform.instance = original);
      SharedPreferencesStorePlatform.instance = _RefusingStore.withData({});
      await expectLater(
        state.rememberReadCursors(pkA, {'tuple': 100}),
        throwsStateError,
      );
      expect(DmSyncState(prefs).readCursors(pkA), isEmpty);
      expect(state.pendingReadRevision(pkA), 0);
    });

    test(
      'returns null for newestSyncedAt and oldestSyncedAt when nothing '
      'persisted',
      () {
        expect(state.newestSyncedAt(pkA), isNull);
        expect(state.oldestSyncedAt(pkA), isNull);
      },
    );

    test(
      'recordSeen sets both newest and oldest for the first event',
      () async {
        await state.recordSeen(pkA, createdAt: tsOldest);

        expect(state.newestSyncedAt(pkA), equals(tsOldest));
        expect(state.oldestSyncedAt(pkA), equals(tsOldest));
      },
    );

    test(
      'recordSeen advances newest monotonically — lower createdAt does '
      'not overwrite',
      () async {
        await state.recordSeen(pkA, createdAt: tsNewer);
        await state.recordSeen(pkA, createdAt: tsMid);

        expect(state.newestSyncedAt(pkA), equals(tsNewer));
      },
    );

    test(
      'recordSeen advances oldest monotonically downward — higher '
      'createdAt does not overwrite oldest',
      () async {
        await state.recordSeen(pkA, createdAt: tsOldest);
        await state.recordSeen(pkA, createdAt: tsNewer);

        expect(state.oldestSyncedAt(pkA), equals(tsOldest));
        expect(state.newestSyncedAt(pkA), equals(tsNewer));
      },
    );

    test(
      "recordSeen scopes state per pubkey — one user's boundary does "
      'not bleed into another',
      () async {
        await state.recordSeen(pkA, createdAt: tsOldest);
        await state.recordSeen(pkA, createdAt: tsNewer);

        expect(state.newestSyncedAt(pkB), isNull);
        expect(state.oldestSyncedAt(pkB), isNull);

        await state.recordSeen(pkB, createdAt: tsOther);

        expect(state.newestSyncedAt(pkA), equals(tsNewer));
        expect(state.oldestSyncedAt(pkA), equals(tsOldest));
        expect(state.newestSyncedAt(pkB), equals(tsOther));
        expect(state.oldestSyncedAt(pkB), equals(tsOther));
      },
    );

    test(
      'clear removes both newest and oldest for the given pubkey and '
      'leaves others intact',
      () async {
        await state.recordSeen(pkA, createdAt: tsOldest);
        await state.recordSeen(pkA, createdAt: tsNewer);
        await state.recordSeen(pkB, createdAt: tsNewest);

        await state.clear(pkA);

        expect(state.newestSyncedAt(pkA), isNull);
        expect(state.oldestSyncedAt(pkA), isNull);
        expect(state.newestSyncedAt(pkB), equals(tsNewest));
        expect(state.oldestSyncedAt(pkB), equals(tsNewest));
      },
    );

    test(
      'clearAll removes sync state for every pubkey and leaves '
      'non-dm keys intact',
      () async {
        await state.recordSeen(pkA, createdAt: tsOldest);
        await state.recordSeen(pkA, createdAt: tsNewer);
        await state.recordSeen(pkB, createdAt: tsNewest);
        await prefs.setString('unrelated_key', 'keep_me');

        await state.clearAll();

        expect(state.newestSyncedAt(pkA), isNull);
        expect(state.oldestSyncedAt(pkA), isNull);
        expect(state.newestSyncedAt(pkB), isNull);
        expect(state.oldestSyncedAt(pkB), isNull);
        expect(prefs.getString('unrelated_key'), equals('keep_me'));
      },
    );

    group('historyDrainComplete', () {
      test('defaults to false when nothing persisted', () {
        expect(state.historyDrainComplete(pkA), isFalse);
      });

      test('markHistoryDrainComplete flips the flag to true', () async {
        await state.markHistoryDrainComplete(pkA);

        expect(state.historyDrainComplete(pkA), isTrue);
      });

      test('is scoped per pubkey', () async {
        await state.markHistoryDrainComplete(pkA);

        expect(state.historyDrainComplete(pkA), isTrue);
        expect(state.historyDrainComplete(pkB), isFalse);
      });

      test('clear re-arms the drain for the given pubkey only', () async {
        await state.markHistoryDrainComplete(pkA);
        await state.markHistoryDrainComplete(pkB);

        await state.clear(pkA);

        expect(state.historyDrainComplete(pkA), isFalse);
        expect(state.historyDrainComplete(pkB), isTrue);
      });

      test('clearAll re-arms the drain for every pubkey', () async {
        await state.markHistoryDrainComplete(pkA);
        await state.markHistoryDrainComplete(pkB);

        await state.clearAll();

        expect(state.historyDrainComplete(pkA), isFalse);
        expect(state.historyDrainComplete(pkB), isFalse);
      });
    });

    // The inbox's recovery gate reads this rather than historyDrainComplete:
    // a forced recovery pass clears the latch on an install whose own replies
    // are already local, and gating on the latch alone hid every request and
    // raised the "haven't finished restoring" banner on each deferral (#8550).
    group('historyDrainCompletedBefore', () {
      test('is false until a drain completes', () async {
        expect(state.historyDrainCompletedBefore(pkA), isFalse);

        await state.migrateHistoryDrainCompletion(pkA);
        await state.setHistoryDrainCursor(pkA, 1234);
        await state.setDrainVersion(pkA, DmSyncState.currentDrainVersion);

        expect(state.historyDrainCompletedBefore(pkA), isFalse);
      });

      test('is true once a drain completes', () async {
        await state.markHistoryDrainComplete(pkA);

        expect(state.historyDrainCompletedBefore(pkA), isTrue);
        expect(state.historyDrainCompletedBefore(pkB), isFalse);
      });

      test(
        'survives a drain-version bump clearing the completion latch',
        () async {
          await state.markHistoryDrainComplete(pkA);
          await state.setDrainVersion(pkA, DmSyncState.currentDrainVersion - 1);

          await state.upgradeDrainVersionIfNeeded(pkA);

          expect(state.historyDrainComplete(pkA), isFalse);
          expect(state.historyDrainCompletedBefore(pkA), isTrue);
        },
      );

      test('survives the own-inbox coverage re-arm', () async {
        await state.markHistoryDrainComplete(pkA);

        await state.rearmDrainForOwnInbox(pkA);

        expect(state.historyDrainComplete(pkA), isFalse);
        expect(state.historyDrainCompletedBefore(pkA), isTrue);
      });

      test(
        'is inferred from drain generation 5 before migration',
        () async {
          await state.setDrainVersion(pkA, 5);

          expect(state.historyDrainComplete(pkA), isFalse);
          expect(state.historyDrainCompletedBefore(pkA), isTrue);
        },
      );

      test('migrates generation 5 to the durable completion record', () async {
        await state.setDrainVersion(pkA, 5);

        await state.migrateHistoryDrainCompletion(pkA);

        expect(state.historyDrainCompletedBefore(pkA), isTrue);
        await state.setDrainVersion(pkA, DmSyncState.currentDrainVersion + 1);
        expect(state.historyDrainCompletedBefore(pkA), isTrue);
      });

      test('keeps a fresh install gated when stamping its version', () async {
        await state.migrateHistoryDrainCompletion(pkA);
        await state.upgradeDrainVersionIfNeeded(pkA);

        expect(state.historyDrainCompletedBefore(pkA), isFalse);
      });

      test(
        'is not implied by a boundary repair on an install that never '
        'completed a drain',
        () async {
          // recordSeen clamps to now, so the poisoned value has to be written
          // the way an older build left it.
          final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          await prefs.setInt('dm.newestSyncedAt.$pkA', nowSec + 7 * 86400);

          await state.repairPoisonedBoundaries(pkA);

          expect(state.historyDrainCursor(pkA), isNotNull);
          expect(state.historyDrainCompletedBefore(pkA), isFalse);
        },
      );

      test('clear and clearAll reset it', () async {
        await state.markHistoryDrainComplete(pkA);
        await state.markHistoryDrainComplete(pkB);

        await state.clear(pkA);
        expect(state.historyDrainCompletedBefore(pkA), isFalse);
        expect(state.historyDrainCompletedBefore(pkB), isTrue);

        await state.clearAll();
        expect(state.historyDrainCompletedBefore(pkB), isFalse);
      });
    });

    group('historyDrainCursor', () {
      test('defaults to null when nothing persisted', () {
        expect(state.historyDrainCursor(pkA), isNull);
      });

      test('setHistoryDrainCursor round-trips the value', () async {
        await state.setHistoryDrainCursor(pkA, 1699000000);

        expect(state.historyDrainCursor(pkA), equals(1699000000));
      });

      test('is scoped per pubkey', () async {
        await state.setHistoryDrainCursor(pkA, 1000);

        expect(state.historyDrainCursor(pkA), equals(1000));
        expect(state.historyDrainCursor(pkB), isNull);
      });

      test('markHistoryDrainComplete clears the cursor', () async {
        await state.setHistoryDrainCursor(pkA, 1000);

        await state.markHistoryDrainComplete(pkA);

        expect(state.historyDrainCursor(pkA), isNull);
        expect(state.historyDrainComplete(pkA), isTrue);
      });

      test('clear removes the cursor for the given pubkey only', () async {
        await state.setHistoryDrainCursor(pkA, 1000);
        await state.setHistoryDrainCursor(pkB, 2000);

        await state.clear(pkA);

        expect(state.historyDrainCursor(pkA), isNull);
        expect(state.historyDrainCursor(pkB), equals(2000));
      });

      test('clearAll removes the cursor for every pubkey', () async {
        await state.setHistoryDrainCursor(pkA, 1000);
        await state.setHistoryDrainCursor(pkB, 2000);

        await state.clearAll();

        expect(state.historyDrainCursor(pkA), isNull);
        expect(state.historyDrainCursor(pkB), isNull);
      });
    });

    group('drainVersion', () {
      test('defaults to 0 when never recorded', () {
        expect(state.drainVersion(pkA), equals(0));
      });

      test('setDrainVersion persists per pubkey', () async {
        await state.setDrainVersion(pkA, 2);

        expect(state.drainVersion(pkA), equals(2));
        expect(state.drainVersion(pkB), equals(0));
      });

      test(
        'upgradeDrainVersionIfNeeded clears a stale completion flag, seeds the '
        'cursor at now, and stamps the current version when below it',
        () async {
          final before = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          // Simulate an established install stranded by an older, buggy drain.
          await state.recordSeen(pkA, createdAt: before - 3600);
          await state.markHistoryDrainComplete(pkA);
          await state.setHistoryDrainCursor(pkA, 1234);
          expect(state.historyDrainComplete(pkA), isTrue);

          await state.upgradeDrainVersionIfNeeded(pkA);
          final after = DateTime.now().millisecondsSinceEpoch ~/ 1000;

          expect(state.historyDrainComplete(pkA), isFalse);
          // Seeded at now, NOT removed. Removing it would let the drain fall
          // back to oldestSyncedAt and re-read only history the install
          // already has, which is the whole defect in #8362.
          expect(
            state.historyDrainCursor(pkA),
            inInclusiveRange(before, after),
          );
          expect(state.drainVersion(pkA), DmSyncState.currentDrainVersion);
        },
      );

      test(
        'the seeded cursor is above a realistic oldestSyncedAt, so the forced '
        'pass covers the recent window a bare clear would skip — #8362',
        () async {
          final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          // Established install: months of history, drain long since latched.
          await state.recordSeen(pkA, createdAt: nowSec - 90 * 86400);
          await state.recordSeen(pkA, createdAt: nowSec - 3600);
          await state.markHistoryDrainComplete(pkA);
          await state.setDrainVersion(pkA, DmSyncState.currentDrainVersion - 1);

          await state.upgradeDrainVersionIfNeeded(pkA);

          final cursor = state.historyDrainCursor(pkA);
          expect(cursor, isNotNull);
          expect(
            cursor,
            greaterThan(state.oldestSyncedAt(pkA)!),
            reason: 'a cursor at oldestSyncedAt cannot reach the stranded band',
          );
          // The band #8361 re-exposes sits just under the two-day overlap.
          expect(cursor, greaterThan(nowSec - 2 * 86400));
        },
      );

      test(
        're-arms a completed pre-guard drain with no recorded messages',
        () async {
          final before = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          await state.markHistoryDrainComplete(pkA);
          await state.setDrainVersion(pkA, 0);

          expect(state.newestSyncedAt(pkA), isNull);
          expect(state.oldestSyncedAt(pkA), isNull);

          await state.upgradeDrainVersionIfNeeded(pkA);

          final after = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          expect(state.historyDrainComplete(pkA), isFalse);
          expect(
            state.historyDrainCursor(pkA),
            inInclusiveRange(before, after),
          );
          expect(state.drainVersion(pkA), DmSyncState.currentDrainVersion);
        },
      );

      test(
        'preserves an in-progress drain cursor while stamping its version',
        () async {
          await state.setHistoryDrainCursor(pkA, 1234);
          await state.setDrainVersion(pkA, 0);

          await state.upgradeDrainVersionIfNeeded(pkA);

          expect(state.historyDrainComplete(pkA), isFalse);
          expect(state.historyDrainCursor(pkA), 1234);
          expect(state.drainVersion(pkA), DmSyncState.currentDrainVersion);
        },
      );

      test(
        'upgradeDrainVersionIfNeeded is idempotent at the current version',
        () async {
          await state.upgradeDrainVersionIfNeeded(pkA);
          // A genuine completion at the current version must survive a second
          // upgrade pass (no re-drain loop on every inbox open).
          await state.markHistoryDrainComplete(pkA);

          await state.upgradeDrainVersionIfNeeded(pkA);

          expect(state.historyDrainComplete(pkA), isTrue);
          expect(state.drainVersion(pkA), DmSyncState.currentDrainVersion);
        },
      );

      test(
        'forces a one-time re-drain for installs stranded at the pre-#5304 '
        'drain version (2)',
        () async {
          // #5304 bumped the drain version so installs whose earlier drain
          // completed before the user's own messages were recovered (which
          // stranded established chats under "Message requests") get one fresh
          // recovery pass under the new recovery-aware gate + NIP-04 recovery.
          expect(
            DmSyncState.currentDrainVersion,
            greaterThanOrEqualTo(3),
            reason: 'drain version must advance past the pre-#5304 value (2)',
          );

          await state.recordSeen(
            pkA,
            createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000 - 3600,
          );
          await state.setDrainVersion(pkA, 2);
          await state.markHistoryDrainComplete(pkA);

          await state.upgradeDrainVersionIfNeeded(pkA);

          expect(state.historyDrainComplete(pkA), isFalse);
          expect(state.drainVersion(pkA), DmSyncState.currentDrainVersion);
        },
      );

      test('clear and clearAll reset the drain version', () async {
        await state.setDrainVersion(pkA, DmSyncState.currentDrainVersion);
        await state.setDrainVersion(pkB, DmSyncState.currentDrainVersion);

        await state.clear(pkA);
        expect(state.drainVersion(pkA), equals(0));
        expect(state.drainVersion(pkB), DmSyncState.currentDrainVersion);

        await state.clearAll();
        expect(state.drainVersion(pkB), equals(0));
      });
    });

    group('belowWindowRequeryAt (#8439)', () {
      test('is null until a re-query below the window has finished', () {
        expect(state.belowWindowRequeryAt(pkA), isNull);
        expect(state.belowWindowRequeryTop(pkA), isNull);
      });

      test('returns the time and window start it was recorded with', () async {
        await state.recordBelowWindowRequery(pkA, at: tsMid, top: tsOldest);

        expect(state.belowWindowRequeryAt(pkA), equals(tsMid));
        expect(state.belowWindowRequeryTop(pkA), equals(tsOldest));
      });

      test('is per pubkey', () async {
        await state.recordBelowWindowRequery(pkA, at: tsMid, top: tsOldest);

        expect(state.belowWindowRequeryAt(pkB), isNull);
        expect(state.belowWindowRequeryTop(pkB), isNull);
      });

      test('clear and clearAll reset it', () async {
        await state.recordBelowWindowRequery(pkA, at: tsMid, top: tsOldest);
        await state.recordBelowWindowRequery(pkB, at: tsNewer, top: tsMid);

        await state.clear(pkA);
        expect(state.belowWindowRequeryAt(pkA), isNull);
        expect(state.belowWindowRequeryTop(pkA), isNull);
        expect(state.belowWindowRequeryAt(pkB), equals(tsNewer));
        expect(state.belowWindowRequeryTop(pkB), equals(tsMid));

        await state.clearAll();
        expect(state.belowWindowRequeryAt(pkB), isNull);
        expect(state.belowWindowRequeryTop(pkB), isNull);
      });
    });

    group('belowWindowRequeryAttemptAt (#8439)', () {
      test('is null until a re-query below the window has started', () {
        expect(state.belowWindowRequeryAttemptAt(pkA), isNull);
      });

      test('returns the time it was recorded at, per pubkey', () async {
        await state.setBelowWindowRequeryAttemptAt(pkA, tsMid);

        expect(state.belowWindowRequeryAttemptAt(pkA), equals(tsMid));
        expect(state.belowWindowRequeryAttemptAt(pkB), isNull);
      });

      test('clear and clearAll reset it', () async {
        await state.setBelowWindowRequeryAttemptAt(pkA, tsMid);
        await state.setBelowWindowRequeryAttemptAt(pkB, tsNewer);

        await state.clear(pkA);
        expect(state.belowWindowRequeryAttemptAt(pkA), isNull);
        expect(state.belowWindowRequeryAttemptAt(pkB), equals(tsNewer));

        await state.clearAll();
        expect(state.belowWindowRequeryAttemptAt(pkB), isNull);
      });
    });

    group('dmRelayListPublished (#4974)', () {
      test('defaults to false and flips to true after marking', () async {
        expect(state.dmRelayListPublished(pkA), isFalse);
        await state.markDmRelayListPublished(pkA);
        expect(state.dmRelayListPublished(pkA), isTrue);
      });

      test('is per-pubkey — marking one does not affect another', () async {
        await state.markDmRelayListPublished(pkA);
        expect(state.dmRelayListPublished(pkA), isTrue);
        expect(state.dmRelayListPublished(pkB), isFalse);
      });

      test('clear removes only the selected pubkey marker', () async {
        await state.markDmRelayListPublished(pkA);
        await state.markDmRelayListPublished(pkB);

        await state.clear(pkA);

        expect(state.dmRelayListPublished(pkA), isFalse);
        expect(state.dmRelayListPublished(pkB), isTrue);
      });

      test('clearAll removes all markers and leaves unrelated keys', () async {
        await state.markDmRelayListPublished(pkA);
        await state.markDmRelayListPublished(pkB);
        await prefs.setString('unrelated_key', 'keep_me');

        await state.clearAll();

        expect(state.dmRelayListPublished(pkA), isFalse);
        expect(state.dmRelayListPublished(pkB), isFalse);
        expect(prefs.getString('unrelated_key'), equals('keep_me'));
      });
    });

    group('unauthenticated rumor timestamps', () {
      // A NIP-59 rumor is unsigned, so `created_at` is attacker-chosen.
      // Absolute out-of-bounds values keep these deterministic without
      // needing to control the wall clock.
      const year2100 = 4102444800;
      const epochOne = 1;

      int nowSec() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

      test('recordSeen caps a far-future createdAt at now', () async {
        await state.recordSeen(pkA, createdAt: year2100);

        final newest = state.newestSyncedAt(pkA);
        expect(newest, isNotNull);
        expect(newest, lessThan(year2100));
        expect(newest, closeTo(nowSec(), 5));
      });

      test('recordSeen caps oldest for a first far-future createdAt', () async {
        await state.recordSeen(pkA, createdAt: year2100);

        final oldest = state.oldestSyncedAt(pkA);
        expect(oldest, isNotNull);
        expect(oldest, lessThan(year2100));
        expect(oldest, closeTo(nowSec(), 5));
      });

      test(
        'recordSeen floors newest for a first implausibly old createdAt',
        () async {
          await state.recordSeen(pkA, createdAt: epochOne);

          expect(
            state.newestSyncedAt(pkA),
            equals(DmSyncState.minPlausibleCreatedAt),
          );
        },
      );

      test(
        'a capped createdAt cannot push the live since: filter past now',
        () async {
          await state.recordSeen(pkA, createdAt: year2100);

          // DmRepository.startListening derives `since` this way; if it ever
          // lands in the future the relay returns nothing and the inbox is
          // silently blackholed.
          final since = state.newestSyncedAt(pkA)! - 2 * 86400;
          expect(since, lessThan(nowSec()));
        },
      );

      test('recordSeen floors an implausibly old createdAt', () async {
        await state.recordSeen(pkA, createdAt: epochOne);

        expect(
          state.oldestSyncedAt(pkA),
          equals(DmSyncState.minPlausibleCreatedAt),
        );
      });

      test('recordSeen leaves an in-range createdAt untouched', () async {
        final honest = nowSec() - 60;

        await state.recordSeen(pkA, createdAt: honest);

        expect(state.newestSyncedAt(pkA), equals(honest));
        expect(state.oldestSyncedAt(pkA), equals(honest));
      });

      test(
        'repairPoisonedBoundaries heals a cursor persisted by an older build '
        'and re-arms the drain',
        () async {
          // Simulate a pre-guard build having written the poisoned value.
          await prefs.setInt('dm.newestSyncedAt.$pkA', year2100);
          await state.markHistoryDrainComplete(pkA);
          await state.setHistoryDrainCursor(pkA, tsOldest);
          expect(state.historyDrainComplete(pkA), isTrue);

          await state.repairPoisonedBoundaries(pkA);

          expect(state.newestSyncedAt(pkA), closeTo(nowSec(), 5));
          expect(state.historyDrainComplete(pkA), isFalse);
          expect(state.historyDrainCursor(pkA), closeTo(nowSec(), 5));
          expect(state.historyDrainCompletedBefore(pkA), isTrue);
        },
      );

      test('repairPoisonedBoundaries heals an implausibly old floor', () async {
        await prefs.setInt('dm.oldestSyncedAt.$pkA', epochOne);

        await state.repairPoisonedBoundaries(pkA);

        expect(
          state.oldestSyncedAt(pkA),
          equals(DmSyncState.minPlausibleCreatedAt),
        );
      });

      test(
        'repairPoisonedBoundaries heals an implausibly future oldest',
        () async {
          await prefs.setInt('dm.oldestSyncedAt.$pkA', year2100);

          await state.repairPoisonedBoundaries(pkA);

          expect(state.oldestSyncedAt(pkA), closeTo(nowSec(), 5));
          expect(state.historyDrainCursor(pkA), closeTo(nowSec(), 5));
        },
      );

      test(
        'repairPoisonedBoundaries is a no-op for healthy boundaries',
        () async {
          final honest = nowSec() - 3600;
          await state.recordSeen(pkA, createdAt: honest);
          await state.markHistoryDrainComplete(pkA);

          await state.repairPoisonedBoundaries(pkA);

          expect(state.newestSyncedAt(pkA), equals(honest));
          expect(state.oldestSyncedAt(pkA), equals(honest));
          // A healthy install must not be forced through a re-drain.
          expect(state.historyDrainComplete(pkA), isTrue);
        },
      );

      test(
        'repairPoisonedBoundaries is a no-op when nothing is stored',
        () async {
          await state.repairPoisonedBoundaries(pkA);

          expect(state.newestSyncedAt(pkA), isNull);
          expect(state.oldestSyncedAt(pkA), isNull);
        },
      );
    });

    group('newestWireSyncedAt (#8209)', () {
      const year2100 = 4102444800;
      int nowSec() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

      test('defaults to null when nothing has been processed', () {
        expect(state.newestWireSyncedAt(pkA), isNull);
      });

      test('recordWireSeen persists the wire stamp', () async {
        await state.recordWireSeen(pkA, createdAt: tsMid);

        expect(state.newestWireSyncedAt(pkA), equals(tsMid));
      });

      test(
        'recordWireSeen advances monotonically — an older wire stamp does '
        'not roll the boundary back',
        () async {
          await state.recordWireSeen(pkA, createdAt: tsNewer);
          await state.recordWireSeen(pkA, createdAt: tsMid);

          expect(state.newestWireSyncedAt(pkA), equals(tsNewer));
        },
      );

      test(
        'the wire boundary is independent of the rumor boundary, so a '
        'backdated wrap cannot advance `since:` past its own stamp',
        () async {
          // One NIP-17 message: the rumor carries the honest send time, the
          // outer wrap is backdated ~1 day per NIP-17. Recording only the
          // rumor clock is what left `since:` a day ahead of the stamp the
          // relay filters. See #8209.
          const rumorAt = tsNewest;
          const wireAt = tsNewest - 86400;

          await state.recordSeen(pkA, createdAt: rumorAt);
          await state.recordWireSeen(pkA, createdAt: wireAt);

          expect(state.newestSyncedAt(pkA), equals(rumorAt));
          expect(state.newestWireSyncedAt(pkA), equals(wireAt));
        },
      );

      test('recordWireSeen is scoped per pubkey', () async {
        await state.recordWireSeen(pkA, createdAt: tsMid);

        expect(state.newestWireSyncedAt(pkB), isNull);
      });

      test(
        'recordWireSeen clamps a future wire stamp to now — an ephemeral '
        'key signs its own stamp, so the signature does not make it honest',
        () async {
          await state.recordWireSeen(pkA, createdAt: year2100);

          final stored = state.newestWireSyncedAt(pkA);
          expect(stored, isNotNull);
          expect(stored, lessThan(year2100));
          expect(stored, closeTo(nowSec(), 5));
        },
      );

      test(
        'recordWireSeen floors an implausibly old wire stamp',
        () async {
          await state.recordWireSeen(pkA, createdAt: 1);

          expect(
            state.newestWireSyncedAt(pkA),
            equals(DmSyncState.minPlausibleCreatedAt),
          );
        },
      );

      test(
        'repairPoisonedBoundaries heals a wire boundary poisoned by a build '
        'without the clamp, and re-arms the drain',
        () async {
          await prefs.setInt('dm.newestWireSyncedAt.$pkA', year2100);
          await state.markHistoryDrainComplete(pkA);
          expect(state.historyDrainComplete(pkA), isTrue);

          await state.repairPoisonedBoundaries(pkA);

          expect(state.newestWireSyncedAt(pkA), closeTo(nowSec(), 5));
          expect(state.historyDrainComplete(pkA), isFalse);
        },
      );

      test(
        'repairPoisonedBoundaries leaves a healthy wire boundary alone',
        () async {
          final honest = nowSec() - 3600;
          await state.recordWireSeen(pkA, createdAt: honest);
          await state.markHistoryDrainComplete(pkA);

          await state.repairPoisonedBoundaries(pkA);

          expect(state.newestWireSyncedAt(pkA), equals(honest));
          expect(state.historyDrainComplete(pkA), isTrue);
        },
      );

      test('clear removes the wire boundary for that pubkey only', () async {
        await state.recordWireSeen(pkA, createdAt: tsMid);
        await state.recordWireSeen(pkB, createdAt: tsNewer);

        await state.clear(pkA);

        expect(state.newestWireSyncedAt(pkA), isNull);
        expect(state.newestWireSyncedAt(pkB), equals(tsNewer));
      });

      test('clearAll removes the wire boundary for every pubkey', () async {
        await state.recordWireSeen(pkA, createdAt: tsMid);
        await state.recordWireSeen(pkB, createdAt: tsNewer);

        await state.clearAll();

        expect(state.newestWireSyncedAt(pkA), isNull);
        expect(state.newestWireSyncedAt(pkB), isNull);
      });
    });

    group('catch-up debt', () {
      const relayA = 'wss://a.example';
      const relayB = 'wss://b.example';

      test('is empty when nothing was recorded', () {
        expect(state.catchUpDebt(pkA), isEmpty);
      });

      test('records each relay with its floor and top', () async {
        await state.addCatchUpDebt(pkA, const [
          DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsMid),
          DmCatchUpDebt(relay: relayB, floor: tsOldest),
        ]);

        expect(state.catchUpDebt(pkA), const [
          DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsMid),
          DmCatchUpDebt(relay: relayB, floor: tsOldest),
        ]);
        expect(state.catchUpDebt(pkB), isEmpty);
      });

      test(
        'merges a relay recorded again into one range covering both',
        () async {
          await state.addCatchUpDebt(pkA, const [
            DmCatchUpDebt(relay: relayA, floor: tsMid, until: tsNewer),
          ]);
          await state.addCatchUpDebt(pkA, const [
            DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsMid),
          ]);

          expect(state.catchUpDebt(pkA), const [
            DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsNewer),
          ]);
        },
      );

      test('an unbounded top wins a merge', () async {
        await state.addCatchUpDebt(pkA, const [
          DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsMid),
        ]);
        await state.addCatchUpDebt(pkA, const [
          DmCatchUpDebt(relay: relayA, floor: tsMid),
        ]);

        expect(state.catchUpDebt(pkA), const [
          DmCatchUpDebt(relay: relayA, floor: tsOldest),
        ]);
      });

      test("moves a relay's top down as it is read", () async {
        await state.addCatchUpDebt(pkA, const [
          DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsNewer),
          DmCatchUpDebt(relay: relayB, floor: tsOldest, until: tsNewer),
        ]);

        final moved = await state.replaceCatchUpDebt(
          pkA,
          const DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsNewer),
          const DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsMid),
        );

        expect(moved, isTrue);
        expect(state.catchUpDebt(pkA), const [
          DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsMid),
          DmCatchUpDebt(relay: relayB, floor: tsOldest, until: tsNewer),
        ]);
      });

      test(
        "keeps a relay's top that was recorded again after it was read",
        () async {
          await state.addCatchUpDebt(pkA, const [
            DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsMid),
          ]);
          await state.addCatchUpDebt(pkA, const [
            DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsNewer),
          ]);

          final moved = await state.replaceCatchUpDebt(
            pkA,
            const DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsMid),
            const DmCatchUpDebt(
              relay: relayA,
              floor: tsOldest,
              until: tsOldest + 1,
            ),
          );

          expect(moved, isFalse);
          expect(state.catchUpDebt(pkA), const [
            DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsNewer),
          ]);
        },
      );

      test('forgets one relay once it is read', () async {
        await state.addCatchUpDebt(pkA, const [
          DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsNewer),
          DmCatchUpDebt(relay: relayB, floor: tsOldest, until: tsNewer),
        ]);

        final cleared = await state.clearCatchUpDebt(
          pkA,
          const DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsNewer),
        );

        expect(cleared, isTrue);
        expect(state.catchUpDebt(pkA), const [
          DmCatchUpDebt(relay: relayB, floor: tsOldest, until: tsNewer),
        ]);
      });

      test('keeps a relay recorded again after it was read', () async {
        await state.addCatchUpDebt(pkA, const [
          DmCatchUpDebt(relay: relayA, floor: tsMid, until: tsNewer),
        ]);
        await state.addCatchUpDebt(pkA, const [
          DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsMid),
        ]);

        final cleared = await state.clearCatchUpDebt(
          pkA,
          const DmCatchUpDebt(relay: relayA, floor: tsMid, until: tsNewer),
        );

        expect(cleared, isFalse);
        expect(state.catchUpDebt(pkA), const [
          DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsNewer),
        ]);
      });

      test('bounds a recorded top to the clock skew it tolerates', () async {
        final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        await state.addCatchUpDebt(pkA, [
          DmCatchUpDebt(
            relay: relayA,
            floor: tsOldest,
            until: now + 365 * 86400,
          ),
        ]);

        expect(
          state.catchUpDebt(pkA).single.until,
          inInclusiveRange(
            now + DmSyncState.maxFutureSkewSeconds,
            now + DmSyncState.maxFutureSkewSeconds + 5,
          ),
        );
      });

      test('clear removes it for the given pubkey only', () async {
        await state.addCatchUpDebt(pkA, const [
          DmCatchUpDebt(relay: relayA, floor: tsOldest),
        ]);
        await state.addCatchUpDebt(pkB, const [
          DmCatchUpDebt(relay: relayA, floor: tsOldest),
        ]);

        await state.clear(pkA);

        expect(state.catchUpDebt(pkA), isEmpty);
        expect(state.catchUpDebt(pkB), hasLength(1));
      });

      test('clearAll removes it for every pubkey', () async {
        await state.addCatchUpDebt(pkA, const [
          DmCatchUpDebt(relay: relayA, floor: tsOldest),
        ]);
        await state.addCatchUpDebt(pkB, const [
          DmCatchUpDebt(relay: relayA, floor: tsOldest),
        ]);

        await state.clearAll();

        expect(state.catchUpDebt(pkA), isEmpty);
        expect(state.catchUpDebt(pkB), isEmpty);
      });

      test('reads a malformed record as empty', () async {
        await prefs.setString('dm.catchUpDebt.$pkA', 'not json');

        expect(state.catchUpDebt(pkA), isEmpty);
      });

      group('when the store refuses the write', () {
        late SharedPreferencesStorePlatform originalStore;

        setUp(() async {
          await state.addCatchUpDebt(pkA, const [
            DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsNewer),
          ]);
          originalStore = SharedPreferencesStorePlatform.instance;
          SharedPreferencesStorePlatform.instance = _RefusingStore.withData(
            await originalStore.getAll(),
          );
          SharedPreferences.resetStatic();
          state = DmSyncState(await SharedPreferences.getInstance());
        });

        tearDown(() {
          SharedPreferencesStorePlatform.instance = originalStore;
          SharedPreferences.resetStatic();
        });

        test('recording throws', () async {
          await expectLater(
            state.addCatchUpDebt(pkA, const [
              DmCatchUpDebt(relay: relayB, floor: tsOldest),
            ]),
            throwsA(isA<DmCatchUpDebtNotSavedException>()),
          );
        });

        test('moving a top throws', () async {
          await expectLater(
            state.replaceCatchUpDebt(
              pkA,
              const DmCatchUpDebt(
                relay: relayA,
                floor: tsOldest,
                until: tsNewer,
              ),
              const DmCatchUpDebt(relay: relayA, floor: tsOldest, until: tsMid),
            ),
            throwsA(isA<DmCatchUpDebtNotSavedException>()),
          );
        });

        test('forgetting the last relay throws', () async {
          await expectLater(
            state.clearCatchUpDebt(
              pkA,
              const DmCatchUpDebt(
                relay: relayA,
                floor: tsOldest,
                until: tsNewer,
              ),
            ),
            throwsA(isA<DmCatchUpDebtNotSavedException>()),
          );
        });
      });
    });
  });
}
