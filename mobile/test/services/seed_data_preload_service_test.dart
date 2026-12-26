// ABOUTME: Regression tests for retired archive data on fresh and existing installs.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/classic_viner_seed_preload_service.dart';
import 'package:openvine/services/seed_data_preload_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

import '../helpers/flutter_assets_channel.dart';

class _ClassicVinerService extends ClassicVinerSeedPreloadService {
  bool imported = false;

  @override
  Future<void> importProfilesIfNeeded({
    required UserProfilesDao userProfilesDao,
    required ProfileStatsDao profileStatsDao,
  }) async {
    imported = true;
  }
}

final String _author = 'a' * 64;
final String _profile = '1' * 64;
final String _video = '2' * 64;
final String _unrelated = '3' * 64;
final _stamp = DateTime.utc(2025, 12);

/// The shipped snapshot's stamps carry no time zone.
final String _manifestStamp = _stamp.toIso8601String().replaceFirst('Z', '');

/// The 2100 expiry released importers stored. A literal, so that changing
/// [neverExpiresAtUnix] fails these tests.
const _importedExpiry = 4102444800;
const _networkExpiry = 2000000000;

String _manifest() => jsonEncode({
  'meta': {'generated_at': '2026-04-18T00:00:00Z'},
  'events': [
    for (final id in [_profile, _video])
      {
        'id': id,
        'pubkey': _author,
        'created_at': 1234567890,
        'kind': id == _profile ? 0 : 34236,
        'tags': <List<String>>[],
        'content': '{}',
        'sig': 'b' * 128,
      },
  ],
  'profiles': [
    {
      'pubkey': _author,
      'event_id': _profile,
      'created_at': '2025-11-01T00:00:00Z',
      'last_fetched': _manifestStamp,
    },
  ],
  'metrics': [
    {'event_id': _video, 'updated_at': _manifestStamp},
  ],
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SeedDataPreloadService', () {
    late AppDatabase db;
    late _ClassicVinerService classic;
    late String payload;
    late int assetReads;
    late SharedPreferences preferences;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      db = AppDatabase.test(NativeDatabase.memory());
      classic = _ClassicVinerService();
      payload = _manifest();
      assetReads = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', (message) async {
            if (message == null ||
                utf8.decode(message.buffer.asUint8List()) !=
                    'assets/seed_data/seed_events.json') {
              return null;
            }
            assetReads++;
            return ByteData.sublistView(
              Uint8List.fromList(utf8.encode(payload)),
            );
          });
    });

    tearDown(() async {
      rootBundle.clear();
      restoreFlutterAssetsDefaultHandler();
      await db.close();
    });

    Future<void> run() => SeedDataPreloadService.loadSeedDataIfNeeded(
      db,
      preferences: preferences,
      classicVinerService: classic,
    );

    Future<void> populate() async {
      for (final id in [_video, _profile, _unrelated]) {
        await db
            .into(db.nostrEvents)
            .insert(
              NostrEventRow(
                id: id,
                pubkey: _author,
                createdAt: 1234567890,
                kind: id == _profile ? 0 : 34236,
                tags: '[]',
                content: '{}',
                sig: 'b' * 128,
                expireAt: id == _unrelated ? _networkExpiry : _importedExpiry,
                signatureVerified: false,
              ),
            );
      }
      await db
          .into(db.userProfiles)
          .insert(
            UserProfileRow(
              pubkey: _author,
              eventId: _profile,
              createdAt: DateTime.utc(2025, 11),
              lastFetched: _stamp,
            ),
          );
      await db
          .into(db.videoMetrics)
          .insert(
            VideoMetricRow(eventId: _video, updatedAt: _stamp),
          );
    }

    test('fresh installs never import the retired snapshot', () async {
      await run();
      expect(assetReads, 0);
      expect(await db.nostrEventsDao.getEventCount(), 0);
      expect(await db.select(db.userProfiles).get(), isEmpty);
      expect(await db.select(db.videoMetrics).get(), isEmpty);
      expect(classic.imported, isTrue);
    });

    test('upgrade removes only the bundled revisions and metrics', () async {
      await populate();
      await db
          .into(db.videoMetrics)
          .insert(VideoMetricRow(eventId: _unrelated, updatedAt: _stamp));
      expect(await db.nostrEventsDao.getEventCount(), 3);
      await run();
      expect((await db.select(db.nostrEvents).getSingle()).id, _unrelated);
      expect(await db.select(db.userProfiles).get(), isEmpty);
      expect(
        (await db.select(db.videoMetrics).getSingle()).eventId,
        _unrelated,
      );
      expect(classic.imported, isTrue);
    });

    test('later launches still import curated profiles', () async {
      await run();
      classic.imported = false;
      await run();
      expect(classic.imported, isTrue);
    });

    test('matches the import after a time zone change', () async {
      await populate();
      await db.customStatement(
        'UPDATE user_profiles SET last_fetched = last_fetched - 50400',
      );
      await db.customStatement(
        'UPDATE video_metrics SET updated_at = updated_at + 43200',
      );
      await run();
      expect(await db.select(db.userProfiles).get(), isEmpty);
      expect(await db.select(db.videoMetrics).get(), isEmpty);
      expect(await db.nostrEventsDao.getEventCount(), 1);
    });

    test(
      'a malformed asset preserves caches and leaves cleanup retryable',
      () async {
        await populate();
        payload = '{';
        await run();
        expect(classic.imported, isTrue);
        expect(await db.nostrEventsDao.getEventCount(), 3);
        payload = _manifest();
        await run();
        expect(await db.nostrEventsDao.getEventCount(), 1);
      },
    );

    test(
      'an asset of the wrong shape does not stop curated profiles',
      () async {
        await populate();
        payload = '[]';
        await run();
        expect(classic.imported, isTrue);
        expect(await db.nostrEventsDao.getEventCount(), 3);
      },
    );

    test('removes a leftover projection even after event eviction', () async {
      await populate();
      await db.delete(db.nostrEvents).go();
      await run();
      expect(await db.select(db.userProfiles).get(), isEmpty);
      expect(await db.select(db.videoMetrics).get(), isEmpty);
    });

    test('removes a profile left over on its own', () async {
      await populate();
      await db.delete(db.nostrEvents).go();
      await db.delete(db.videoMetrics).go();
      await run();
      expect(await db.select(db.userProfiles).get(), isEmpty);
    });

    test('keeps a newer revision from the same author', () async {
      await populate();
      final revision = '4' * 64;
      await db.customStatement(
        'UPDATE user_profiles SET event_id = ?, display_name = ?',
        [revision, 'Current'],
      );
      await run();
      final profile = await db.userProfilesDao.getProfile(_author);
      expect(profile?.eventId, revision);
      expect(profile?.displayName, 'Current');
      expect(await db.nostrEventsDao.getEventCount(), 1);
    });

    test(
      'keeps network events and their projections under the same IDs',
      () async {
        await populate();
        await db.customStatement(
          'UPDATE event SET signature_verified = 1 WHERE id = ?',
          [_profile],
        );
        await db.customStatement(
          'UPDATE event SET expire_at = ? WHERE id = ?',
          [2000000000, _video],
        );
        await run();
        expect(await db.nostrEventsDao.getEventCount(), 3);
        expect(
          (await db.select(db.userProfiles).getSingle()).eventId,
          _profile,
        );
        expect((await db.select(db.videoMetrics).getSingle()).eventId, _video);
      },
    );

    test(
      'preserves refreshed projections and avoids orphaning metrics',
      () async {
        await populate();
        await db.customStatement(
          'UPDATE user_profiles SET last_fetched = 1800000000',
        );
        await db.customStatement(
          'UPDATE video_metrics SET updated_at = 1800000000, likes = 42',
        );
        await run();
        expect(
          (await db.select(db.userProfiles).getSingle()).eventId,
          _profile,
        );
        expect((await db.select(db.videoMetrics).getSingle()).likes, 42);
        expect(await db.nostrEventsDao.getEventCount(), 3);
      },
    );

    // The projection stamps move 15 hours, just outside the 14-hour window.
    for (final (refreshed, update, kept) in [
      (
        'profile event',
        "UPDATE event SET signature_verified = 1 WHERE id = '$_profile'",
        _profile,
      ),
      (
        'video event',
        "UPDATE event SET expire_at = $_networkExpiry WHERE id = '$_video'",
        _video,
      ),
      (
        'cached profile',
        'UPDATE user_profiles SET last_fetched = last_fetched + 54000',
        _profile,
      ),
      (
        'metrics row',
        'UPDATE video_metrics SET updated_at = updated_at - 54000',
        _video,
      ),
    ]) {
      test('a refreshed $refreshed stays while the rest is removed', () async {
        await populate();
        await db.customStatement(update);
        await run();
        final events = await db.select(db.nostrEvents).get();
        expect(events.map((e) => e.id), unorderedEquals([kept, _unrelated]));
        expect(
          await db.select(db.userProfiles).get(),
          hasLength(kept == _profile ? 1 : 0),
        );
        expect(
          await db.select(db.videoMetrics).get(),
          hasLength(kept == _video ? 1 : 0),
        );
      });
    }

    test('kept rows expire like any other cached event', () async {
      await populate();
      await db.customStatement(
        'UPDATE event SET signature_verified = 1 WHERE id != ?',
        [_unrelated],
      );
      await run();
      expect(await db.nostrEventsDao.getEventCount(), 3);

      final later = DateTime.now().add(defaultEventCacheExpiry * 2);
      await db.nostrEventsDao.deleteExpiredEvents(
        later.millisecondsSinceEpoch ~/ 1000,
      );
      expect((await db.select(db.nostrEvents).getSingle()).id, _unrelated);
    });

    test('rolls back, retries and leaves later writes alone', () async {
      await populate();
      await db.customStatement(
        'CREATE TRIGGER stop_cleanup BEFORE DELETE ON event '
        "BEGIN SELECT RAISE(ABORT, 'retry'); END",
      );
      await run();
      expect(classic.imported, isTrue);
      expect(await db.nostrEventsDao.getEventCount(), 3);
      expect(await db.select(db.userProfiles).get(), hasLength(1));
      expect(await db.select(db.videoMetrics).get(), hasLength(1));

      await db.customStatement('DROP TRIGGER stop_cleanup');
      await run();
      expect(await db.nostrEventsDao.getEventCount(), 1);
      await db.delete(db.nostrEvents).go();
      await populate();
      await run();
      expect(await db.nostrEventsDao.getEventCount(), 3);
    });

    test('a failed cleanup logs its cause', () async {
      await LogCaptureService().clearAllLogs();
      addTearDown(LogCaptureService().clearAllLogs);
      await populate();
      await db.customStatement(
        'CREATE TRIGGER stop_cleanup BEFORE DELETE ON event '
        "BEGIN SELECT RAISE(ABORT, 'no space left'); END",
      );
      await run();
      final warning = LogCaptureService()
          .getRecentLogs(minLevel: LogLevel.warning)
          .singleWhere((entry) => entry.name == 'SeedDataPreload');
      expect(warning.error, contains('no space left'));
      expect(warning.stackTrace, isNotNull);
    });
  });
}
