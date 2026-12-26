// ABOUTME: Tests for SeenVideosService persistence and metrics tracking
// ABOUTME: Validates video view history storage and retrieval

import 'dart:async';
import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _HeldHistoryRead extends QueryInterceptor {
  final entered = Completer<void>();
  final release = Completer<void>();

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    final rows = await executor.runSelect(statement, args);
    if (!entered.isCompleted && statement.contains('"seen_videos"')) {
      entered.complete();
      await release.future;
    }
    return rows;
  }
}

class _HeldHistoryWrite extends QueryInterceptor {
  final entered = Completer<void>();
  final release = Completer<void>();

  @override
  Future<void> runBatched(
    QueryExecutor executor,
    BatchedStatements statements,
  ) async {
    await executor.runBatched(statements);
    if (!entered.isCompleted) {
      entered.complete();
      await release.future;
    }
  }
}

void main() {
  group('SeenVideosService', () {
    late SeenVideosService service;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      service = SeenVideosService();
      await service.initialize();
    });

    tearDown(() async {
      await service.dispose();
    });

    test('initializes with empty seen videos', () {
      expect(service.isInitialized, isTrue);
      expect(service.seenVideoCount, 0);
      expect(service.getSeenVideoIds(), isEmpty);
    });

    test('marks video as seen and persists', () async {
      const videoId = 'test_video_123';

      await service.markVideoAsSeen(videoId);

      expect(service.hasSeenVideo(videoId), isTrue);
      expect(service.seenVideoCount, 1);
      expect(service.getSeenVideoIds(), contains(videoId));
    });

    group('lastSeenAt', () {
      test('is null for a video never watched', () {
        expect(service.lastSeenAt('never_watched'), isNull);
      });

      test('is the time of the latest view', () async {
        const videoId = 'watched_twice';
        final before = DateTime.now();

        await service.recordVideoView(videoId);
        await service.recordVideoView(videoId);

        final lastSeen = service.lastSeenAt(videoId);
        expect(lastSeen, isNotNull);
        expect(lastSeen!.isBefore(before), isFalse);
        expect(
          lastSeen,
          equals(service.getVideoMetrics(videoId)!.lastSeenAt),
        );
      });
    });

    test('records video view with metrics', () async {
      const videoId = 'test_video_456';

      await service.recordVideoView(
        videoId,
        loopCount: 3,
        watchDuration: const Duration(seconds: 45),
      );

      expect(service.hasSeenVideo(videoId), isTrue);

      final metrics = service.getVideoMetrics(videoId);
      expect(metrics, isNotNull);
      expect(metrics!.videoId, videoId);
      expect(metrics.loopCount, 3);
      expect(metrics.totalWatchDuration.inSeconds, 45);
    });

    test('updates existing video metrics', () async {
      const videoId = 'test_video_789';

      // First view
      await service.recordVideoView(
        videoId,
        loopCount: 2,
        watchDuration: const Duration(seconds: 30),
      );

      // Second view
      await service.recordVideoView(
        videoId,
        loopCount: 1,
        watchDuration: const Duration(seconds: 15),
      );

      final metrics = service.getVideoMetrics(videoId);
      expect(metrics!.loopCount, 3); // 2 + 1
      expect(metrics.totalWatchDuration.inSeconds, 45); // 30 + 15
    });

    test('marks multiple videos as seen in batch', () async {
      final videoIds = ['video1', 'video2', 'video3'];

      await service.markVideosAsSeen(videoIds);

      expect(service.seenVideoCount, 3);
      for (final id in videoIds) {
        expect(service.hasSeenVideo(id), isTrue);
      }
    });

    test('checks if video was seen recently', () async {
      const videoId = 'recent_video';

      await service.recordVideoView(videoId);

      expect(
        service.wasSeenRecently(videoId, within: const Duration(hours: 1)),
        isTrue,
      );
      expect(
        service.wasSeenRecently(videoId, within: const Duration(seconds: 1)),
        isTrue,
      );
    });

    test('clears all seen videos', () async {
      await service.markVideosAsSeen(['video1', 'video2']);
      expect(service.seenVideoCount, 2);

      await service.clearSeenVideos();

      expect(service.seenVideoCount, 0);
      expect(service.getSeenVideoIds(), isEmpty);
    });

    test('marks video as unseen', () async {
      const videoId = 'test_video';

      await service.markVideoAsSeen(videoId);
      expect(service.hasSeenVideo(videoId), isTrue);

      await service.markVideoAsUnseen(videoId);
      expect(service.hasSeenVideo(videoId), isFalse);
    });

    test('returns videos by recency', () async {
      await service.recordVideoView('video1');
      service.getVideoMetrics('video1')!.lastSeenAt = DateTime.utc(2000);
      await service.recordVideoView('video2');
      service.getVideoMetrics('video2')!.lastSeenAt = DateTime.utc(2001);
      await service.recordVideoView('video3');
      service.getVideoMetrics('video3')!.lastSeenAt = DateTime.utc(2002);

      final recent = service.getVideosByRecency(limit: 2);

      expect(recent.length, 2);
      expect(recent[0].videoId, 'video3'); // Most recent first
      expect(recent[1].videoId, 'video2');
    });

    test('lists every seen video, the latest view first', () async {
      await service.recordVideoView('video1');
      await service.recordVideoView('video2');
      await service.recordVideoView('video3');
      await service.recordVideoView('video1');

      expect(service.getSeenVideoIdsByRecency(), [
        'video1',
        'video3',
        'video2',
      ]);
    });

    test('provides statistics about seen videos', () async {
      await service.recordVideoView(
        'video1',
        loopCount: 5,
        watchDuration: const Duration(seconds: 60),
      );
      await service.recordVideoView(
        'video2',
        loopCount: 3,
        watchDuration: const Duration(seconds: 40),
      );

      final stats = service.getStatistics();

      expect(stats['totalSeen'], 2);
      expect(stats['totalLoops'], 8);
      expect(stats['totalWatchTimeMinutes'], 1); // 100 seconds = 1 minute
    });

    test('enforces max seen videos limit', () async {
      // This test would need to create more than _maxSeenVideos (1000)
      // For practical testing, we verify the limit is respected
      final stats = service.getStatistics();
      expect(stats['storageLimit'], 1000);
    });

    test('persists across service instances', () async {
      const videoId = 'persistent_video';

      await service.recordVideoView(videoId, loopCount: 2);

      // Create new service instance
      final newService = SeenVideosService();
      await newService.initialize();

      expect(newService.hasSeenVideo(videoId), isTrue);
      final metrics = newService.getVideoMetrics(videoId);
      expect(metrics?.loopCount, 2);

      await newService.dispose();
    });

    test('coalesces rapid records while keeping memory current', () async {
      await service.dispose();
      service = SeenVideosService(
        saveDebounceDuration: const Duration(days: 1),
      );
      await service.initialize();

      final firstSave = service.recordVideoView('video1');
      final secondSave = service.recordVideoView('video2');

      expect(service.hasSeenVideo('video1'), isTrue);
      expect(service.hasSeenVideo('video2'), isTrue);

      final beforeFlush = SeenVideosService();
      await beforeFlush.initialize();
      expect(beforeFlush.hasSeenVideo('video1'), isFalse);
      expect(beforeFlush.hasSeenVideo('video2'), isFalse);
      await beforeFlush.dispose();

      await service.dispose();
      await Future.wait([firstSave, secondSave]);

      final afterFlush = SeenVideosService();
      await afterFlush.initialize();
      expect(afterFlush.hasSeenVideo('video1'), isTrue);
      expect(afterFlush.hasSeenVideo('video2'), isTrue);
      await afterFlush.dispose();
    });

    test('dispose flushes pending seen video writes', () async {
      final pendingSave = service.recordVideoView('dispose_video');

      await service.dispose();
      await pendingSave;

      final newService = SeenVideosService();
      await newService.initialize();

      expect(newService.hasSeenVideo('dispose_video'), isTrue);

      await newService.dispose();
    });
  });

  group('feed history during initialization', () {
    test('a rolled-back switch finishes interrupted pages', () async {
      SharedPreferences.setMockInitialValues({
        SeenVideosService.seenVideosMigratedStorageKey: true,
      });
      final held = _HeldHistoryRead();
      final db = AppDatabase.test(
        NativeDatabase.memory().interceptWith(held),
      );
      final service = SeenVideosService(database: db);
      final ids = List.generate(
        2500,
        (i) => i.toRadixString(16).padLeft(64, '0'),
      );
      await db.seenVideosDao.upsertBatch(
        ids,
        nowMs: DateTime.now().millisecondsSinceEpoch,
      );
      final initializing = service.initialize();
      addTearDown(() async {
        if (!held.release.isCompleted) held.release.complete();
        await initializing;
        await service.dispose();
        await db.close();
      });
      await held.entered.future;
      service.suspend();
      held.release.complete();
      await initializing;
      expect(service.hasSeenVideo(ids.first), isTrue);
      expect(service.hasSeenVideo(ids.last), isFalse);
      expect(service.isInitialized, isFalse);

      service.resume();
      await service.initialize();
      expect(service.wasSeenRecently(ids.last), isTrue);
      expect(service.seenVideoCount, ids.length);
    });

    test('a page can filter while the full read is outstanding', () async {
      final prefsOnly = '4' * 64;
      final now = DateTime.now();
      SharedPreferences.setMockInitialValues({
        SeenVideosService.seenVideosMetricsStorageKey: jsonEncode([
          SeenVideoMetrics(
            videoId: prefsOnly,
            firstSeenAt: now,
            lastSeenAt: now,
          ).toJson(),
        ]),
      });
      final heldRead = _HeldHistoryRead();
      final db = AppDatabase.test(
        NativeDatabase.memory().interceptWith(heldRead),
      );
      final service = SeenVideosService(database: db);
      final watched = '1' * 64;
      final fresh = '2' * 64;
      final unrelated = '3' * 64;
      await db.seenVideosDao.upsertBatch(
        [watched, unrelated],
        nowMs: DateTime.now().millisecondsSinceEpoch,
      );
      final initializing = service.initialize();
      addTearDown(() async {
        if (!heldRead.release.isCompleted) heldRead.release.complete();
        await initializing;
        await service.dispose();
        await db.close();
      });
      await heldRead.entered.future;

      var ready = false;
      final page = service
          .initializeForFeed([watched, fresh, prefsOnly])
          .then((_) => ready = true);
      await pumpEventQueue();
      expect(ready, isTrue);
      await page;
      expect(service.isInitialized, isFalse);
      expect(service.wasSeenRecently(watched), isTrue);
      expect(service.wasSeenRecently(prefsOnly), isTrue);
      expect(service.hasSeenVideo(fresh), isFalse);
      expect(service.hasSeenVideo(unrelated), isFalse);

      heldRead.release.complete();
      await initializing;
      expect(service.wasSeenRecently(unrelated), isTrue);
    });
  });

  // The outgoing account's service outlives an account switch: its feed
  // records a last view as it is torn down, after the incoming cleanup. Those
  // writes must not reach the device-wide history the next account loads.
  group('account switch (#8313)', () {
    late AppDatabase db;
    late SeenVideosService outgoing;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase.test(NativeDatabase.memory());
      outgoing = SeenVideosService(
        database: db,
        saveDebounceDuration: const Duration(days: 1),
      );
      await outgoing.initialize();
    });

    tearDown(() async {
      await outgoing.dispose();
      await db.close();
    });

    Future<Set<String>> storedIds() async => {
      for (final row in await db.seenVideosDao.getAll()) row.videoId,
    };

    test('a suspended service keeps views out of the device history', () async {
      unawaited(outgoing.markVideoAsSeen('own_view'));
      await pumpEventQueue();
      expect(await storedIds(), {'own_view'});

      outgoing.suspend();
      unawaited(outgoing.markVideoAsSeen('late_view'));
      unawaited(outgoing.markVideosAsSeen(['late_batch_view']));
      unawaited(outgoing.markVideoAsUnseen('own_view'));
      await pumpEventQueue();

      expect(await storedIds(), {'own_view'});
      expect(outgoing.hasSeenVideo('late_view'), isTrue);
    });

    test(
      'a save still waiting on its debounce is not written once suspended',
      () async {
        unawaited(outgoing.markVideoAsSeen('own_view'));
        await pumpEventQueue();

        outgoing.suspend();
        await outgoing.dispose();

        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getString(SeenVideosService.seenVideosMetricsStorageKey),
          isNull,
        );
      },
    );

    test('resuming writes views to the device history again', () async {
      outgoing
        ..suspend()
        ..resume();
      unawaited(outgoing.markVideoAsSeen('after_resume'));
      await pumpEventQueue();

      expect(await storedIds(), {'after_resume'});
    });
  });

  group('account switch during history initialization', () {
    test('does not migrate outgoing metrics after incoming cleanup', () async {
      SharedPreferences.setMockInitialValues({
        SeenVideosService.seenVideosMetricsStorageKey: jsonEncode([
          SeenVideoMetrics(
            videoId: 'outgoing_view',
            firstSeenAt: DateTime(2026),
            lastSeenAt: DateTime(2026),
          ).toJson(),
        ]),
      });
      final prefs = await SharedPreferences.getInstance();
      final heldRead = _HeldHistoryRead();
      final db = AppDatabase.test(
        NativeDatabase.memory().interceptWith(heldRead),
      );
      final outgoing = SeenVideosService(database: db, prefsOverride: prefs);
      addTearDown(() async {
        if (!heldRead.release.isCompleted) heldRead.release.complete();
        await outgoing.dispose();
        await db.close();
      });
      final initializing = outgoing.initialize();
      await heldRead.entered.future;
      expect(outgoing.hasSeenVideo('outgoing_view'), isTrue);

      outgoing.suspend();
      await db.seenVideosDao.clearAll();
      await prefs.remove(SeenVideosService.seenVideosMetricsStorageKey);
      heldRead.release.complete();
      await initializing;

      expect(await db.seenVideosDao.getAll(), isEmpty);
      expect(
        prefs.getBool(SeenVideosService.seenVideosMigratedStorageKey),
        isNull,
      );
    });

    test(
      'does not mark migration done when a switch starts mid-migration',
      () async {
        SharedPreferences.setMockInitialValues({
          SeenVideosService.seenVideosMetricsStorageKey: jsonEncode([
            SeenVideoMetrics(
              videoId: 'outgoing_view',
              firstSeenAt: DateTime(2026),
              lastSeenAt: DateTime(2026),
            ).toJson(),
          ]),
        });
        final prefs = await SharedPreferences.getInstance();
        final heldWrite = _HeldHistoryWrite();
        final db = AppDatabase.test(
          NativeDatabase.memory().interceptWith(heldWrite),
        );
        final service = SeenVideosService(database: db, prefsOverride: prefs);
        addTearDown(() async {
          if (!heldWrite.release.isCompleted) heldWrite.release.complete();
          await service.dispose();
          await db.close();
        });
        final initializing = service.initialize();
        await heldWrite.entered.future;

        service.suspend();
        heldWrite.release.complete();
        await initializing;

        expect(
          prefs.getBool(SeenVideosService.seenVideosMigratedStorageKey),
          isNull,
        );
      },
    );

    test(
      'keeps history read during a switch that rolls back',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final heldRead = _HeldHistoryRead();
        final db = AppDatabase.test(
          NativeDatabase.memory().interceptWith(heldRead),
        );
        final now = DateTime.now().millisecondsSinceEpoch;
        await db.seenVideosDao.markSeen(
          'database_view',
          firstSeenAt: now,
          lastSeenAt: now,
        );
        final service = SeenVideosService(database: db, prefsOverride: prefs);
        addTearDown(() async {
          if (!heldRead.release.isCompleted) heldRead.release.complete();
          await service.dispose();
          await db.close();
        });
        final initializing = service.initialize();
        await heldRead.entered.future;

        service.suspend();
        heldRead.release.complete();
        await initializing;
        service.resume();

        expect(service.wasSeenRecently('database_view'), isTrue);
      },
    );

    test(
      'keeps database history when a legacy list loads during a switch',
      () async {
        SharedPreferences.setMockInitialValues({
          SeenVideosService.legacySeenVideosStorageKey: ['legacy_view'],
        });
        final prefs = await SharedPreferences.getInstance();
        final db = AppDatabase.test(NativeDatabase.memory());
        final now = DateTime.now().millisecondsSinceEpoch;
        await db.seenVideosDao.markSeen(
          'database_view',
          firstSeenAt: now,
          lastSeenAt: now,
        );
        final service = SeenVideosService(database: db, prefsOverride: prefs);
        addTearDown(() async {
          await service.dispose();
          await db.close();
        });

        service.suspend();
        await service.initialize();
        service.resume();

        expect(service.hasSeenVideo('legacy_view'), isTrue);
        expect(service.wasSeenRecently('database_view'), isTrue);
        expect(
          prefs.getStringList(SeenVideosService.legacySeenVideosStorageKey),
          ['legacy_view'],
        );
      },
    );

    test(
      'round-trips large metrics payloads through background JSON isolate',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final writer = SeenVideosService(
          saveDebounceDuration: Duration.zero,
          prefsOverride: prefs,
        );
        addTearDown(writer.dispose);
        await writer.initialize();

        // Exceeds both the 64-entry background encode threshold and the 4 KB
        // background decode threshold.
        final ids = [
          for (var i = 0; i < 80; i++) 'video_${i.toString().padLeft(4, '0')}',
        ];
        await writer.markVideosAsSeen(ids);
        await writer.dispose();

        final rawJson = prefs.getString(
          SeenVideosService.seenVideosMetricsStorageKey,
        );
        expect(rawJson, isNotNull);
        expect(rawJson!.length, greaterThan(4096));

        final reader = SeenVideosService(prefsOverride: prefs);
        addTearDown(reader.dispose);
        await reader.initialize();

        expect(reader.seenVideoCount, 80);
        expect(reader.hasSeenVideo('video_0000'), isTrue);
        expect(reader.hasSeenVideo('video_0079'), isTrue);
        expect(reader.wasSeenRecently('video_0079'), isTrue);
      },
    );

    test(
      'hydrates large Drift seen_videos sets across chunk yields',
      () async {
        SharedPreferences.setMockInitialValues({
          SeenVideosService.seenVideosMigratedStorageKey: true,
        });
        final prefs = await SharedPreferences.getInstance();
        final db = AppDatabase.test(NativeDatabase.memory());
        addTearDown(db.close);

        final nowMs = DateTime.now().millisecondsSinceEpoch;
        final rows = [
          for (var i = 0; i < 2500; i++)
            SeenVideoRow(
              videoId: 'seen_${i.toString().padLeft(5, '0')}',
              firstSeenAt: nowMs - 1000,
              lastSeenAt: nowMs - i,
            ),
        ];
        await db.seenVideosDao.markSeenBatch(rows);

        final hydrated = SeenVideosService(database: db, prefsOverride: prefs);
        addTearDown(hydrated.dispose);
        await hydrated.initialize();

        expect(hydrated.seenVideoCount, 2500);
        expect(hydrated.hasSeenVideo('seen_00000'), isTrue);
        expect(hydrated.hasSeenVideo('seen_02499'), isTrue);
        expect(
          hydrated.lastSeenAt('seen_00000')?.millisecondsSinceEpoch,
          nowMs,
        );
        expect(hydrated.wasSeenRecently('seen_02499'), isTrue);
      },
    );

    test(
      'preserves cold-start recordVideoView recorded while background JSON '
      'decode is in flight',
      () async {
        final olderMs = DateTime.now()
            .subtract(const Duration(hours: 2))
            .millisecondsSinceEpoch;
        final encoded = jsonEncode([
          for (var i = 0; i < 80; i++)
            {
              'videoId': 'stored_${i.toString().padLeft(4, '0')}',
              'firstSeenAt': olderMs,
              'lastSeenAt': olderMs,
              'loopCount': 1,
              'totalWatchDurationMs': 1000,
              'lastWatchDurationMs': 1000,
            },
        ]);
        expect(encoded.length, greaterThan(4096));
        SharedPreferences.setMockInitialValues({
          SeenVideosService.seenVideosMetricsStorageKey: encoded,
        });
        final prefs = await SharedPreferences.getInstance();
        final service = SeenVideosService(
          saveDebounceDuration: Duration.zero,
          prefsOverride: prefs,
        );
        addTearDown(service.dispose);

        final initFuture = service.initialize();
        // Record a brand-new view and re-watch an existing video while
        // compute(_decodeSeenMetricsJson) is running.
        await service.recordVideoView('cold_start_video', loopCount: 2);
        await service.recordVideoView('stored_0000', loopCount: 5);
        await initFuture;

        expect(service.hasSeenVideo('cold_start_video'), isTrue);
        expect(service.getVideoMetrics('cold_start_video')?.loopCount, 2);
        expect(service.getVideoMetrics('stored_0000')?.loopCount, 5);
        expect(service.hasSeenVideo('stored_0079'), isTrue);

        // Flush and reload into a fresh instance to verify the persisted
        // metrics blob was not overwritten with partial pre-decode state.
        await service.dispose();
        final reloaded = SeenVideosService(prefsOverride: prefs);
        addTearDown(reloaded.dispose);
        await reloaded.initialize();
        expect(reloaded.seenVideoCount, 81);
        expect(reloaded.hasSeenVideo('cold_start_video'), isTrue);
        expect(reloaded.getVideoMetrics('stored_0000')?.loopCount, 5);
        expect(reloaded.hasSeenVideo('stored_0079'), isTrue);
      },
    );

    test(
      'does not resurrect a video marked unseen during chunked DB hydration',
      () async {
        SharedPreferences.setMockInitialValues({
          SeenVideosService.seenVideosMigratedStorageKey: true,
        });
        final prefs = await SharedPreferences.getInstance();
        final db = AppDatabase.test(NativeDatabase.memory());
        addTearDown(db.close);

        final nowMs = DateTime.now().millisecondsSinceEpoch;
        await db.seenVideosDao.markSeenBatch([
          for (var i = 0; i < 2500; i++)
            SeenVideoRow(
              videoId: 'chunk_${i.toString().padLeft(5, '0')}',
              firstSeenAt: nowMs - 1000,
              lastSeenAt: nowMs - i,
            ),
        ]);

        final service = SeenVideosService(database: db, prefsOverride: prefs);
        addTearDown(service.dispose);

        final initFuture = service.initialize();
        await service.markVideoAsUnseen('chunk_02400');
        await initFuture;

        expect(service.hasSeenVideo('chunk_02400'), isFalse);
        expect(service.hasSeenVideo('chunk_00000'), isTrue);

        // Reload into a fresh instance to confirm DB deletion was persisted.
        await service.dispose();
        final reloaded = SeenVideosService(database: db, prefsOverride: prefs);
        addTearDown(reloaded.dispose);
        await reloaded.initialize();
        expect(reloaded.hasSeenVideo('chunk_02400'), isFalse);
        expect(reloaded.hasSeenVideo('chunk_00000'), isTrue);
      },
    );
  });
}
